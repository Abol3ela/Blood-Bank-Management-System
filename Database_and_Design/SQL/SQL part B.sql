/* =====================================================================
   Blood Management System – PART B: Patient & Dispensing Module
   Platform : Microsoft SQL Server (T-SQL)
   Run Part A first (Donor, Donation, Inventory), then this script.
   ===================================================================== */

USE BloodBankDB;
GO

IF OBJECT_ID('dbo.Inventory', 'U') IS NULL
    THROW 50001, 'Inventory table is missing. Run Part A first.', 1;
GO

/* =====================================================================
   1 & 2. TABLES + KEYS & CONSTRAINTS
   ===================================================================== */

-- Drop in reverse dependency order (safe re-run)
IF OBJECT_ID('dbo.Dispensing',    'U') IS NOT NULL DROP TABLE dbo.Dispensing;
IF OBJECT_ID('dbo.Patient_Phone', 'U') IS NOT NULL DROP TABLE dbo.Patient_Phone;
IF OBJECT_ID('dbo.Patient',       'U') IS NOT NULL DROP TABLE dbo.Patient;
GO

-- 1) Patient
CREATE TABLE dbo.Patient (
    Patient_ID          INT           NOT NULL,
    First_Name          NVARCHAR(50)  NOT NULL,
    Last_Name           NVARCHAR(50)  NOT NULL,
    Gender              CHAR(1)       NOT NULL,
    Date_Of_Birth       DATE          NOT NULL,
    Needed_Blood_Group  VARCHAR(3)    NOT NULL,

    CONSTRAINT PK_Patient            PRIMARY KEY (Patient_ID),
    CONSTRAINT CK_Patient_Gender     CHECK (Gender IN ('M','F')),
    CONSTRAINT CK_Patient_BloodGroup CHECK (Needed_Blood_Group IN ('A+','A-','B+','B-','AB+','AB-','O+','O-')),
    CONSTRAINT CK_Patient_DOB        CHECK (Date_Of_Birth <= CAST(GETDATE() AS DATE))
);
GO

-- 2) Patient_Phone  (multi-valued attribute: one patient -> many phones)
CREATE TABLE dbo.Patient_Phone (
    Patient_ID    INT          NOT NULL,
    Phone_Number  VARCHAR(11)  NOT NULL,

    CONSTRAINT PK_Patient_Phone      PRIMARY KEY (Patient_ID, Phone_Number),
    CONSTRAINT UQ_Patient_Phone_Num  UNIQUE (Phone_Number),
    CONSTRAINT CK_Patient_Phone_Fmt  CHECK (LEN(Phone_Number) = 11
                                            AND Phone_Number LIKE '01[0125]%'
                                            AND Phone_Number NOT LIKE '%[^0-9]%'),
    CONSTRAINT FK_PatientPhone_Patient FOREIGN KEY (Patient_ID)
        REFERENCES dbo.Patient(Patient_ID)
        ON UPDATE CASCADE
        ON DELETE CASCADE          -- phones are removed with the patient
);
GO

-- 3) Dispensing
CREATE TABLE dbo.Dispensing (
    Transaction_ID         INT         NOT NULL,
    Patient_ID             INT         NOT NULL,
    Requested_Blood_Group  VARCHAR(3)  NOT NULL,
    Quantity_Issued        INT         NOT NULL,
    Transaction_Date       DATE        NOT NULL CONSTRAINT DF_Dispensing_Date DEFAULT (CAST(GETDATE() AS DATE)),

    CONSTRAINT PK_Dispensing           PRIMARY KEY (Transaction_ID),
    CONSTRAINT CK_Dispensing_Qty       CHECK (Quantity_Issued > 0),
    CONSTRAINT CK_Dispensing_Date      CHECK (Transaction_Date <= CAST(GETDATE() AS DATE)),
    CONSTRAINT CK_Dispensing_BG        CHECK (Requested_Blood_Group IN ('A+','A-','B+','B-','AB+','AB-','O+','O-')),
    CONSTRAINT FK_Dispensing_Patient   FOREIGN KEY (Patient_ID)
        REFERENCES dbo.Patient(Patient_ID)
        ON UPDATE CASCADE
        ON DELETE NO ACTION,       -- a patient with dispensing history cannot be deleted
    CONSTRAINT FK_Dispensing_Inventory FOREIGN KEY (Requested_Blood_Group)
        REFERENCES dbo.Inventory(Blood_Group)
);
GO

/* =====================================================================
   3. SAMPLE DATA
   ===================================================================== */

INSERT INTO dbo.Patient (Patient_ID, First_Name, Last_Name, Gender, Date_Of_Birth, Needed_Blood_Group)
VALUES
 (1, N'Ahmed',   N'Ali',     'M', '1990-05-12', 'A+'),
 (2, N'Mona',    N'Hassan',  'F', '1985-09-20', 'O+'),
 (3, N'Omar',    N'Mahmoud', 'M', '2000-02-15', 'B+'),
 (4, N'Sara',    N'Ibrahim', 'F', '1995-11-08', 'AB+'),
 (5, N'Youssef', N'Khaled',  'M', '1978-07-25', 'O-');

INSERT INTO dbo.Patient_Phone (Patient_ID, Phone_Number)
VALUES
 (1, '01012345678'), (1, '01112345678'),
 (2, '01223456789'),
 (3, '01034567890'),
 (4, '01145678901'),
 (5, '01256789012');
GO

/* =====================================================================
   4. DISPENSING TRANSACTION
      Insert dispensing + decrease Inventory as ONE unit of work
   ===================================================================== */

CREATE OR ALTER PROCEDURE dbo.sp_AddDispensing
    @Transaction_ID         INT,
    @Patient_ID             INT,
    @Requested_Blood_Group  VARCHAR(3),
    @Quantity_Issued        INT,
    @Transaction_Date       DATE = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;      -- any runtime error rolls back the whole transaction

    DECLARE @Patient_Blood_Group VARCHAR(3);
    DECLARE @Available_Quantity  INT;

    BEGIN TRY
        BEGIN TRANSACTION;

        IF @Quantity_Issued <= 0
            THROW 50011, 'Quantity must be greater than zero.', 1;

        -- 1) Validate patient and blood group
        SELECT @Patient_Blood_Group = Needed_Blood_Group
        FROM dbo.Patient
        WHERE Patient_ID = @Patient_ID;

        IF @Patient_Blood_Group IS NULL
            THROW 50012, 'Patient does not exist.', 1;

        IF @Requested_Blood_Group <> @Patient_Blood_Group
            THROW 50013, 'Requested blood group does not match the patient required blood group.', 1;

        -- 2) Validate date
        SET @Transaction_Date = ISNULL(@Transaction_Date, CAST(GETDATE() AS DATE));

        IF @Transaction_Date > CAST(GETDATE() AS DATE)
            THROW 50014, 'Transaction date cannot be in the future.', 1;

        -- 3) Check available inventory
        SELECT @Available_Quantity = Quantity_ml
        FROM dbo.Inventory WITH (UPDLOCK, HOLDLOCK)
        WHERE Blood_Group = @Requested_Blood_Group;

        IF @Available_Quantity IS NULL
            THROW 50015, 'Blood group not found in Inventory.', 1;

        IF @Available_Quantity < @Quantity_Issued
            THROW 50016, 'Insufficient blood quantity in Inventory.', 1;

        -- 4) Insert the dispensing record
        INSERT INTO dbo.Dispensing (Transaction_ID, Patient_ID, Requested_Blood_Group, Quantity_Issued, Transaction_Date)
        VALUES (@Transaction_ID, @Patient_ID, @Requested_Blood_Group, @Quantity_Issued, @Transaction_Date);

        -- 5) Decrease inventory
        UPDATE dbo.Inventory
        SET    Quantity_ml = Quantity_ml - @Quantity_Issued
        WHERE  Blood_Group    = @Requested_Blood_Group;

        COMMIT TRANSACTION;
        PRINT 'Dispensing completed successfully.';
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        PRINT 'Dispensing failed: ' + ERROR_MESSAGE();
        THROW;      -- re-raise the original error
    END CATCH
END;
GO

-- Sample dispensing transactions (quantities in ml)
EXEC dbo.sp_AddDispensing @Transaction_ID = 1, @Patient_ID = 1, @Requested_Blood_Group = 'A+', @Quantity_Issued = 200, @Transaction_Date = '2026-11-15';
EXEC dbo.sp_AddDispensing @Transaction_ID = 2, @Patient_ID = 2, @Requested_Blood_Group = 'O+', @Quantity_Issued = 250, @Transaction_Date = '2026-11-16';
EXEC dbo.sp_AddDispensing @Transaction_ID = 3, @Patient_ID = 3, @Requested_Blood_Group = 'B+', @Quantity_Issued = 150, @Transaction_Date = '2026-11-17';
EXEC dbo.sp_AddDispensing @Transaction_ID = 4, @Patient_ID = 1, @Requested_Blood_Group = 'A+', @Quantity_Issued = 250, @Transaction_Date = '2026-11-20';
GO

/* =====================================================================
   5. CRUD OPERATIONS
      (wrapped in a transaction and rolled back, so no test data remains)
   ===================================================================== */

BEGIN TRANSACTION;

-- CREATE: insert a new patient + phone
INSERT INTO dbo.Patient (Patient_ID, First_Name, Last_Name, Gender, Date_Of_Birth, Needed_Blood_Group)
VALUES (9999, N'Test', N'Patient', 'M', '2000-01-01', 'A+');

INSERT INTO dbo.Patient_Phone (Patient_ID, Phone_Number) VALUES (9999, '01099998888');

-- READ
SELECT * FROM dbo.Patient       WHERE Patient_ID = 9999;
SELECT * FROM dbo.Patient_Phone WHERE Patient_ID = 9999;

-- UPDATE
UPDATE dbo.Patient
SET    Needed_Blood_Group = 'O+'
WHERE  Patient_ID = 9999;

SELECT * FROM dbo.Patient WHERE Patient_ID = 9999;

-- DELETE: the phone is removed too (ON DELETE CASCADE) -> 0 rows expected
DELETE FROM dbo.Patient WHERE Patient_ID = 9999;
SELECT * FROM dbo.Patient_Phone WHERE Patient_ID = 9999;

ROLLBACK TRANSACTION;
GO

-- DELETE (blocked): patient 1 HAS dispensing history -> FK error 547
BEGIN TRY
    DELETE FROM dbo.Patient WHERE Patient_ID = 1;
END TRY
BEGIN CATCH
    PRINT 'Expected delete restriction: ' + ERROR_MESSAGE();
END CATCH;
GO

/* =====================================================================
   6. SQL QUERIES
   ===================================================================== */

-- 6.1 Display all patients
SELECT * FROM dbo.Patient ORDER BY Patient_ID;

-- 6.2 Display all patient phone numbers
SELECT * FROM dbo.Patient_Phone ORDER BY Patient_ID;

-- 6.3 Search for a patient by ID
DECLARE @SearchID INT = 1;
SELECT * FROM dbo.Patient WHERE Patient_ID = @SearchID;

-- 6.4 Search patients by needed blood group
DECLARE @BG VARCHAR(3) = 'A+';
SELECT Patient_ID, First_Name, Last_Name, Needed_Blood_Group
FROM dbo.Patient
WHERE Needed_Blood_Group = @BG;

-- 6.5 Patient details with their phone numbers
SELECT p.Patient_ID,
       p.First_Name + N' ' + p.Last_Name AS Patient_Name,
       p.Needed_Blood_Group,
       pp.Phone_Number
FROM dbo.Patient p
LEFT JOIN dbo.Patient_Phone pp ON pp.Patient_ID = p.Patient_ID
ORDER BY p.Patient_ID;

-- 6.6 Display all dispensing transactions
SELECT * FROM dbo.Dispensing ORDER BY Transaction_Date, Transaction_ID;

-- 6.7 Dispensing details: Patient + Dispensing + Inventory
SELECT d.Transaction_ID,
       d.Transaction_Date,
       p.Patient_ID,
       p.First_Name + N' ' + p.Last_Name AS Patient_Name,
       d.Requested_Blood_Group,
       d.Quantity_Issued,
       i.Quantity_ml AS Current_Available_ml
FROM dbo.Dispensing d
JOIN dbo.Patient   p ON p.Patient_ID  = d.Patient_ID
JOIN dbo.Inventory i ON i.Blood_Group = d.Requested_Blood_Group
ORDER BY d.Transaction_ID;

-- 6.8 Total issued quantity for each blood group
SELECT Requested_Blood_Group,
       SUM(Quantity_Issued) AS Total_Issued_ml
FROM dbo.Dispensing
GROUP BY Requested_Blood_Group
ORDER BY Requested_Blood_Group;

-- 6.9 Number of dispensing transactions for each patient (0 for patients with none)
SELECT p.Patient_ID,
       p.First_Name + N' ' + p.Last_Name AS Patient_Name,
       COUNT(d.Transaction_ID) AS Transactions_Count
FROM dbo.Patient p
LEFT JOIN dbo.Dispensing d ON d.Patient_ID = p.Patient_ID
GROUP BY p.Patient_ID, p.First_Name, p.Last_Name
ORDER BY p.Patient_ID;

-- 6.10 Dispensing records for a specific patient
DECLARE @PatientID INT = 1;
SELECT Transaction_ID, Transaction_Date, Requested_Blood_Group, Quantity_Issued
FROM dbo.Dispensing
WHERE Patient_ID = @PatientID
ORDER BY Transaction_Date;

-- 6.11 Patient information with dispensing history (patients without transactions included)
SELECT p.Patient_ID,
       p.First_Name + N' ' + p.Last_Name AS Patient_Name,
       d.Transaction_ID,
       d.Transaction_Date,
       d.Requested_Blood_Group,
       d.Quantity_Issued
FROM dbo.Patient p
LEFT JOIN dbo.Dispensing d ON d.Patient_ID = p.Patient_ID
ORDER BY p.Patient_ID, d.Transaction_ID;

-- 6.12 Total inventory across all blood groups
SELECT SUM(Quantity_ml) AS Total_Inventory_ml
FROM dbo.Inventory;

-- 6.13 Low stock: blood groups with less than 500 ml
SELECT Blood_Group, Quantity_ml AS Available_ml
FROM dbo.Inventory
WHERE Quantity_ml < 500
ORDER BY Quantity_ml;

-- 6.14 Donated vs issued quantities by blood group
WITH Donated AS (
    SELECT dr.Blood_Group, SUM(dn.Quantity_ml) AS Total_Donated_ml
    FROM dbo.Donation dn
    JOIN dbo.Donor dr ON dr.Donor_ID = dn.Donor_ID
    GROUP BY dr.Blood_Group
),
Issued AS (
    SELECT Requested_Blood_Group AS Blood_Group, SUM(Quantity_Issued) AS Total_Issued_ml
    FROM dbo.Dispensing
    GROUP BY Requested_Blood_Group
)
SELECT i.Blood_Group,
       COALESCE(dn.Total_Donated_ml, 0) AS Total_Donated_ml,
       COALESCE(iss.Total_Issued_ml, 0) AS Total_Issued_ml,
       i.Quantity_ml                 AS Current_Inventory_ml
FROM dbo.Inventory i
LEFT JOIN Donated dn  ON dn.Blood_Group  = i.Blood_Group
LEFT JOIN Issued  iss ON iss.Blood_Group = i.Blood_Group
ORDER BY i.Blood_Group;
GO

/* =====================================================================
   7. TEST THE DISPENSING TRANSACTION
   ===================================================================== */

-- Before
SELECT * FROM dbo.Inventory WHERE Blood_Group = 'A+';

-- Success: dispense 50 ml (rolled back afterwards so the data stays unchanged)
BEGIN TRANSACTION;
    EXEC dbo.sp_AddDispensing @Transaction_ID = 9001, @Patient_ID = 1, @Requested_Blood_Group = 'A+', @Quantity_Issued = 50;
    SELECT * FROM dbo.Dispensing WHERE Transaction_ID = 9001;
    SELECT * FROM dbo.Inventory  WHERE Blood_Group = 'A+';
ROLLBACK TRANSACTION;
GO

-- Failure: quantity exceeds available inventory
BEGIN TRY
    EXEC dbo.sp_AddDispensing @Transaction_ID = 9002, @Patient_ID = 1, @Requested_Blood_Group = 'A+', @Quantity_Issued = 999999;
END TRY
BEGIN CATCH
    PRINT 'Expected error: ' + ERROR_MESSAGE();
END CATCH;

-- Failure: patient does not exist
BEGIN TRY
    EXEC dbo.sp_AddDispensing @Transaction_ID = 9003, @Patient_ID = 99999, @Requested_Blood_Group = 'A+', @Quantity_Issued = 1;
END TRY
BEGIN CATCH
    PRINT 'Expected error: ' + ERROR_MESSAGE();
END CATCH;

-- Failure: invalid quantity
BEGIN TRY
    EXEC dbo.sp_AddDispensing @Transaction_ID = 9004, @Patient_ID = 1, @Requested_Blood_Group = 'A+', @Quantity_Issued = 0;
END TRY
BEGIN CATCH
    PRINT 'Expected error: ' + ERROR_MESSAGE();
END CATCH;

-- Failure: blood group does not match the patient's needed group
BEGIN TRY
    EXEC dbo.sp_AddDispensing @Transaction_ID = 9005, @Patient_ID = 1, @Requested_Blood_Group = 'O+', @Quantity_Issued = 50;
END TRY
BEGIN CATCH
    PRINT 'Expected error: ' + ERROR_MESSAGE();
END CATCH;

-- Failure: future date
BEGIN TRY
    EXEC dbo.sp_AddDispensing @Transaction_ID = 9006, @Patient_ID = 1, @Requested_Blood_Group = 'A+', @Quantity_Issued = 50, @Transaction_Date = '2099-01-01';
END TRY
BEGIN CATCH
    PRINT 'Expected error: ' + ERROR_MESSAGE();
END CATCH;

-- Confirm no rows were added by the test attempts
SELECT * FROM dbo.Dispensing WHERE Transaction_ID BETWEEN 9001 AND 9006;
GO
