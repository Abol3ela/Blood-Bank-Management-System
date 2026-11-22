/* =====================================================================
   Blood Bank Management System – Complete Database Script (Part A + B)
   Platform : Microsoft SQL Server (T-SQL)
   Matches  : Final ERD & Relational Mapping (7 Tables)
   ===================================================================== */

IF DB_ID('BloodBankDB') IS NULL
BEGIN
    CREATE DATABASE BloodBankDB;
END
GO

USE BloodBankDB;
GO

/* =====================================================================
   1. DROP EXISTING TABLES (Reverse Dependency Order – Safe Re-run)
   ===================================================================== */

IF OBJECT_ID('dbo.Dispensing',    'U') IS NOT NULL DROP TABLE dbo.Dispensing;
IF OBJECT_ID('dbo.Donation',      'U') IS NOT NULL DROP TABLE dbo.Donation;
IF OBJECT_ID('dbo.Patient_Phone', 'U') IS NOT NULL DROP TABLE dbo.Patient_Phone;
IF OBJECT_ID('dbo.Donor_Phone',   'U') IS NOT NULL DROP TABLE dbo.Donor_Phone;
IF OBJECT_ID('dbo.Patient',       'U') IS NOT NULL DROP TABLE dbo.Patient;
IF OBJECT_ID('dbo.Donor',         'U') IS NOT NULL DROP TABLE dbo.Donor;
IF OBJECT_ID('dbo.Inventory',     'U') IS NOT NULL DROP TABLE dbo.Inventory;
GO

/* =====================================================================
   2. TABLES, KEYS & CONSTRAINTS
   ===================================================================== */

-- 1) Inventory (created first because Donation and Dispensing reference it)
CREATE TABLE dbo.Inventory (
    Blood_Group  VARCHAR(3)  NOT NULL,
    Quantity_ml  INT         NOT NULL CONSTRAINT DF_Inventory_Qty DEFAULT (0),

    CONSTRAINT PK_Inventory            PRIMARY KEY (Blood_Group),
    CONSTRAINT CK_Inventory_BloodGroup CHECK (Blood_Group IN ('A+','A-','B+','B-','AB+','AB-','O+','O-')),
    CONSTRAINT CK_Inventory_Qty        CHECK (Quantity_ml >= 0)
);
GO

-- 2) Donor
CREATE TABLE dbo.Donor (
    Donor_ID       INT           NOT NULL,
    First_Name     NVARCHAR(50)  NOT NULL,
    Last_Name      NVARCHAR(50)  NOT NULL,
    Gender         CHAR(1)       NOT NULL,
    Date_Of_Birth  DATE          NOT NULL,
    Blood_Group    VARCHAR(3)    NOT NULL,

    CONSTRAINT PK_Donor            PRIMARY KEY (Donor_ID),
    CONSTRAINT CK_Donor_Gender     CHECK (Gender IN ('M','F')),
    CONSTRAINT CK_Donor_BloodGroup CHECK (Blood_Group IN ('A+','A-','B+','B-','AB+','AB-','O+','O-')),
    CONSTRAINT CK_Donor_Age        CHECK (Date_Of_Birth <= DATEADD(YEAR, -18, CAST(GETDATE() AS DATE))) -- donor must be 18+
);
GO

-- 3) Donor_Phone (multi-valued attribute: one donor -> many phones)
CREATE TABLE dbo.Donor_Phone (
    Donor_ID      INT          NOT NULL,
    Phone_Number  VARCHAR(11)  NOT NULL,

    CONSTRAINT PK_Donor_Phone      PRIMARY KEY (Donor_ID, Phone_Number),
    CONSTRAINT UQ_Donor_Phone_Num  UNIQUE (Phone_Number),
    CONSTRAINT CK_Donor_Phone_Fmt  CHECK (LEN(Phone_Number) = 11
                                          AND Phone_Number LIKE '01[0125]%'
                                          AND Phone_Number NOT LIKE '%[^0-9]%'),
    CONSTRAINT FK_DonorPhone_Donor FOREIGN KEY (Donor_ID)
        REFERENCES dbo.Donor(Donor_ID)
        ON UPDATE CASCADE
        ON DELETE CASCADE
);
GO

-- 4) Donation (links Donor to Inventory via Stored In relationship)
CREATE TABLE dbo.Donation (
    Donation_ID    INT         NOT NULL,
    Donor_ID       INT         NOT NULL,
    Blood_Group    VARCHAR(3)  NOT NULL,
    Donation_Date  DATE        NOT NULL CONSTRAINT DF_Donation_Date DEFAULT (CAST(GETDATE() AS DATE)),
    Quantity_ml    INT         NOT NULL,

    CONSTRAINT PK_Donation           PRIMARY KEY (Donation_ID),
    CONSTRAINT CK_Donation_Qty       CHECK (Quantity_ml BETWEEN 200 AND 500),
    CONSTRAINT CK_Donation_Date      CHECK (Donation_Date <= CAST(GETDATE() AS DATE)),
    CONSTRAINT CK_Donation_BG        CHECK (Blood_Group IN ('A+','A-','B+','B-','AB+','AB-','O+','O-')),
    CONSTRAINT FK_Donation_Donor     FOREIGN KEY (Donor_ID)
        REFERENCES dbo.Donor(Donor_ID)
        ON UPDATE CASCADE
        ON DELETE NO ACTION,
    CONSTRAINT FK_Donation_Inventory FOREIGN KEY (Blood_Group)
        REFERENCES dbo.Inventory(Blood_Group)
);
GO

-- 5) Patient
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

-- 6) Patient_Phone (multi-valued attribute: one patient -> many phones)
CREATE TABLE dbo.Patient_Phone (
    Patient_ID    INT          NOT NULL,
    Phone_Number  VARCHAR(11)  NOT NULL,

    CONSTRAINT PK_Patient_Phone        PRIMARY KEY (Patient_ID, Phone_Number),
    CONSTRAINT UQ_Patient_Phone_Num    UNIQUE (Phone_Number),
    CONSTRAINT CK_Patient_Phone_Fmt    CHECK (LEN(Phone_Number) = 11
                                              AND Phone_Number LIKE '01[0125]%'
                                              AND Phone_Number NOT LIKE '%[^0-9]%'),
    CONSTRAINT FK_PatientPhone_Patient FOREIGN KEY (Patient_ID)
        REFERENCES dbo.Patient(Patient_ID)
        ON UPDATE CASCADE
        ON DELETE CASCADE
);
GO

-- 7) Dispensing (links Patient to Inventory via Fulfills relationship)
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
        ON DELETE NO ACTION,
    CONSTRAINT FK_Dispensing_Inventory FOREIGN KEY (Requested_Blood_Group)
        REFERENCES dbo.Inventory(Blood_Group)
);
GO

/* =====================================================================
   3. STORED PROCEDURES (TRANSACTIONS)
   ===================================================================== */

-- 3.1 Add Donation + Increase Inventory atomically
CREATE OR ALTER PROCEDURE dbo.sp_AddDonation
    @Donation_ID    INT,
    @Donor_ID       INT,
    @Quantity_ml    INT,
    @Donation_Date  DATE = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @Blood_Group VARCHAR(3);

    BEGIN TRY
        BEGIN TRANSACTION;

        -- 1) Validate donor and get blood group
        SELECT @Blood_Group = Blood_Group
        FROM dbo.Donor
        WHERE Donor_ID = @Donor_ID;

        IF @Blood_Group IS NULL
            THROW 50001, 'Donor does not exist.', 1;

        -- 2) Ensure blood group row exists in Inventory (for FK integrity)
        IF NOT EXISTS (SELECT 1 FROM dbo.Inventory WITH (UPDLOCK, HOLDLOCK) WHERE Blood_Group = @Blood_Group)
            INSERT INTO dbo.Inventory (Blood_Group, Quantity_ml)
            VALUES (@Blood_Group, 0);

        -- 3) Insert donation record
        INSERT INTO dbo.Donation (Donation_ID, Donor_ID, Blood_Group, Donation_Date, Quantity_ml)
        VALUES (@Donation_ID, @Donor_ID, @Blood_Group,
                ISNULL(@Donation_Date, CAST(GETDATE() AS DATE)),
                @Quantity_ml);

        -- 4) Increase inventory
        UPDATE dbo.Inventory
        SET    Quantity_ml = Quantity_ml + @Quantity_ml
        WHERE  Blood_Group = @Blood_Group;

        COMMIT TRANSACTION;
        PRINT 'Donation saved and inventory updated successfully.';
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        PRINT 'Donation transaction rolled back: ' + ERROR_MESSAGE();
        THROW;
    END CATCH
END;
GO

-- 3.2 Add Dispensing + Decrease Inventory atomically
CREATE OR ALTER PROCEDURE dbo.sp_AddDispensing
    @Transaction_ID         INT,
    @Patient_ID             INT,
    @Requested_Blood_Group  VARCHAR(3),
    @Quantity_Issued        INT,
    @Transaction_Date       DATE = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @Patient_Blood_Group VARCHAR(3);
    DECLARE @Available_Quantity  INT;

    BEGIN TRY
        BEGIN TRANSACTION;

        IF @Quantity_Issued <= 0
            THROW 50011, 'Quantity must be greater than zero.', 1;

        -- 1) Validate patient and blood group match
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

        -- 4) Insert dispensing record
        INSERT INTO dbo.Dispensing (Transaction_ID, Patient_ID, Requested_Blood_Group, Quantity_Issued, Transaction_Date)
        VALUES (@Transaction_ID, @Patient_ID, @Requested_Blood_Group, @Quantity_Issued, @Transaction_Date);

        -- 5) Decrease inventory
        UPDATE dbo.Inventory
        SET    Quantity_ml = Quantity_ml - @Quantity_Issued
        WHERE  Blood_Group = @Requested_Blood_Group;

        COMMIT TRANSACTION;
        PRINT 'Dispensing completed successfully.';
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        PRINT 'Dispensing failed: ' + ERROR_MESSAGE();
        THROW;
    END CATCH
END;
GO

/* =====================================================================
   4. SAMPLE DATA
   ===================================================================== */

-- Initialize all 8 blood groups in Inventory (matches sum of sample donations below)
INSERT INTO dbo.Inventory (Blood_Group, Quantity_ml)
VALUES ('A+', 900), ('A-', 300), ('B+', 750), ('B-', 450),
       ('AB+', 400), ('AB-', 0), ('O+', 900), ('O-', 450);

-- Sample Donors
INSERT INTO dbo.Donor (Donor_ID, First_Name, Last_Name, Gender, Date_Of_Birth, Blood_Group)
VALUES
 (1, N'Ahmed',   N'Hassan',  'M', '1990-03-15', 'A+'),
 (2, N'Mona',    N'Ali',     'F', '1995-07-22', 'O+'),
 (3, N'Omar',    N'Khaled',  'M', '1988-11-05', 'B+'),
 (4, N'Sara',    N'Mahmoud', 'F', '1998-01-30', 'AB+'),
 (5, N'Youssef', N'Adel',    'M', '1992-09-10', 'O-'),
 (6, N'Nour',    N'Ibrahim', 'F', '2000-05-18', 'A-'),
 (7, N'Karim',   N'Samir',   'M', '1985-12-01', 'B-'),
 (8, N'Laila',   N'Fathy',   'F', '1993-04-25', 'AB-');

-- Sample Donor Phones
INSERT INTO dbo.Donor_Phone (Donor_ID, Phone_Number)
VALUES
 (1, '01001234567'), (1, '01111234567'),
 (2, '01223456789'),
 (3, '01534567890'), (3, '01034567891'),
 (4, '01145678901'),
 (5, '01256789012'),
 (6, '01067890123'),
 (7, '01178901234'),
 (8, '01289012345');

-- Sample Donations (with Blood_Group FK referencing Inventory)
INSERT INTO dbo.Donation (Donation_ID, Donor_ID, Blood_Group, Donation_Date, Quantity_ml)
VALUES
 (1,  1, 'A+',  '2026-01-10', 450),
 (2,  2, 'O+',  '2026-01-15', 450),
 (3,  3, 'B+',  '2026-02-02', 350),
 (4,  1, 'A+',  '2026-03-20', 450),
 (5,  4, 'AB+', '2026-03-25', 400),
 (6,  5, 'O-',  '2026-04-05', 450),
 (7,  2, 'O+',  '2026-04-18', 450),
 (8,  6, 'A-',  '2026-05-07', 300),
 (9,  7, 'B-',  '2026-05-20', 450),
 (10, 3, 'B+',  '2026-06-11', 400);

-- Sample Patients
INSERT INTO dbo.Patient (Patient_ID, First_Name, Last_Name, Gender, Date_Of_Birth, Needed_Blood_Group)
VALUES
 (1, N'Ahmed',   N'Ali',     'M', '1990-05-12', 'A+'),
 (2, N'Mona',    N'Hassan',  'F', '1985-09-20', 'O+'),
 (3, N'Omar',    N'Mahmoud', 'M', '2000-02-15', 'B+'),
 (4, N'Sara',    N'Ibrahim', 'F', '1995-11-08', 'AB+'),
 (5, N'Youssef', N'Khaled',  'M', '1978-07-25', 'O-');

-- Sample Patient Phones
INSERT INTO dbo.Patient_Phone (Patient_ID, Phone_Number)
VALUES
 (1, '01012345678'), (1, '01112345678'),
 (2, '01223456789'),
 (3, '01034567890'),
 (4, '01145678901'),
 (5, '01256789012');

-- Sample Dispensing Transactions (deducts automatically from Inventory)
EXEC dbo.sp_AddDispensing @Transaction_ID = 1, @Patient_ID = 1, @Requested_Blood_Group = 'A+', @Quantity_Issued = 200, @Transaction_Date = '2026-11-15';
EXEC dbo.sp_AddDispensing @Transaction_ID = 2, @Patient_ID = 2, @Requested_Blood_Group = 'O+', @Quantity_Issued = 250, @Transaction_Date = '2026-11-16';
EXEC dbo.sp_AddDispensing @Transaction_ID = 3, @Patient_ID = 3, @Requested_Blood_Group = 'B+', @Quantity_Issued = 150, @Transaction_Date = '2026-11-17';
EXEC dbo.sp_AddDispensing @Transaction_ID = 4, @Patient_ID = 1, @Requested_Blood_Group = 'A+', @Quantity_Issued = 250, @Transaction_Date = '2026-11-20';
GO

/* =====================================================================
   5. CRUD OPERATIONS (Cleaned up / Rolled back so sample data stays pure)
   ===================================================================== */

-- 5A. Donor CRUD
BEGIN TRANSACTION;
    -- CREATE
    INSERT INTO dbo.Donor (Donor_ID, First_Name, Last_Name, Gender, Date_Of_Birth, Blood_Group)
    VALUES (9999, N'Hana', N'Mostafa', 'F', '1997-08-12', 'O+');

    INSERT INTO dbo.Donor_Phone (Donor_ID, Phone_Number)
    VALUES (9999, '01090123456');

    -- READ
    SELECT * FROM dbo.Donor       WHERE Donor_ID = 9999;
    SELECT * FROM dbo.Donor_Phone WHERE Donor_ID = 9999;

    -- UPDATE
    UPDATE dbo.Donor
    SET    Last_Name = N'Mohamed'
    WHERE  Donor_ID = 9999;

    -- DELETE (allowed: no donations -> phones removed by ON DELETE CASCADE)
    DELETE FROM dbo.Donor WHERE Donor_ID = 9999;
    SELECT * FROM dbo.Donor_Phone WHERE Donor_ID = 9999; -- 0 rows expected
ROLLBACK TRANSACTION;
GO

-- Donor DELETE blocked test (Donor 1 has donations -> FK error 547)
BEGIN TRY
    DELETE FROM dbo.Donor WHERE Donor_ID = 1;
END TRY
BEGIN CATCH
    PRINT 'Expected donor delete restriction: ' + ERROR_MESSAGE();
END CATCH;
GO

-- 5B. Patient CRUD
BEGIN TRANSACTION;
    -- CREATE
    INSERT INTO dbo.Patient (Patient_ID, First_Name, Last_Name, Gender, Date_Of_Birth, Needed_Blood_Group)
    VALUES (9999, N'Test', N'Patient', 'M', '2000-01-01', 'A+');

    INSERT INTO dbo.Patient_Phone (Patient_ID, Phone_Number)
    VALUES (9999, '01099998888');

    -- READ
    SELECT * FROM dbo.Patient       WHERE Patient_ID = 9999;
    SELECT * FROM dbo.Patient_Phone WHERE Patient_ID = 9999;

    -- UPDATE
    UPDATE dbo.Patient
    SET    Needed_Blood_Group = 'O+'
    WHERE  Patient_ID = 9999;

    -- DELETE (allowed: no dispensing -> phones removed by ON DELETE CASCADE)
    DELETE FROM dbo.Patient WHERE Patient_ID = 9999;
    SELECT * FROM dbo.Patient_Phone WHERE Patient_ID = 9999; -- 0 rows expected
ROLLBACK TRANSACTION;
GO

-- Patient DELETE blocked test (Patient 1 has dispensing history -> FK error 547)
BEGIN TRY
    DELETE FROM dbo.Patient WHERE Patient_ID = 1;
END TRY
BEGIN CATCH
    PRINT 'Expected patient delete restriction: ' + ERROR_MESSAGE();
END CATCH;
GO

/* =====================================================================
   6. SQL QUERIES & REPORTS
   ===================================================================== */

-- 6.1 Display all donors (with calculated Age)
SELECT Donor_ID, First_Name, Last_Name, Gender, Date_Of_Birth,
       DATEDIFF(YEAR, Date_Of_Birth, GETDATE()) AS Age,
       Blood_Group
FROM dbo.Donor
ORDER BY Donor_ID;

-- 6.2 Search donor by ID
DECLARE @SearchDonorID INT = 3;
SELECT * FROM dbo.Donor WHERE Donor_ID = @SearchDonorID;

-- 6.3 Search donors by blood group
DECLARE @SearchDonorBG VARCHAR(3) = 'O+';
SELECT Donor_ID, First_Name, Last_Name, Blood_Group
FROM dbo.Donor
WHERE Blood_Group = @SearchDonorBG;

-- 6.4 Donors with phone numbers (one row per donor)
SELECT d.Donor_ID,
       d.First_Name + N' ' + d.Last_Name AS Donor_Name,
       d.Blood_Group,
       STRING_AGG(p.Phone_Number, ', ') AS Phone_Numbers
FROM dbo.Donor d
LEFT JOIN dbo.Donor_Phone p ON p.Donor_ID = d.Donor_ID
GROUP BY d.Donor_ID, d.First_Name, d.Last_Name, d.Blood_Group
ORDER BY d.Donor_ID;

-- 6.5 Display all donations
SELECT * FROM dbo.Donation ORDER BY Donation_Date, Donation_ID;

-- 6.6 Donations made by a specific donor
DECLARE @DonorID INT = 1;
SELECT Donation_ID, Blood_Group, Donation_Date, Quantity_ml
FROM dbo.Donation
WHERE Donor_ID = @DonorID
ORDER BY Donation_Date;

-- 6.7 Donor information with donation history (including donors with no donations)
SELECT d.Donor_ID,
       d.First_Name + N' ' + d.Last_Name AS Donor_Name,
       d.Blood_Group,
       dn.Donation_ID,
       dn.Donation_Date,
       dn.Quantity_ml
FROM dbo.Donor d
LEFT JOIN dbo.Donation dn ON dn.Donor_ID = d.Donor_ID
ORDER BY d.Donor_ID, dn.Donation_Date;

-- 6.8 Total donated quantity for each blood group
SELECT Blood_Group,
       SUM(Quantity_ml) AS Total_Donated_ml
FROM dbo.Donation
GROUP BY Blood_Group
ORDER BY Total_Donated_ml DESC;

-- 6.9 Number of donations made by each donor
SELECT d.Donor_ID,
       d.First_Name + N' ' + d.Last_Name AS Donor_Name,
       COUNT(dn.Donation_ID) AS Donations_Count
FROM dbo.Donor d
LEFT JOIN dbo.Donation dn ON dn.Donor_ID = d.Donor_ID
GROUP BY d.Donor_ID, d.First_Name, d.Last_Name
ORDER BY Donations_Count DESC;

-- 6.10 Display all patients (with calculated Age)
SELECT Patient_ID, First_Name, Last_Name, Gender, Date_Of_Birth,
       DATEDIFF(YEAR, Date_Of_Birth, GETDATE()) AS Age,
       Needed_Blood_Group
FROM dbo.Patient
ORDER BY Patient_ID;

-- 6.11 Patients with their phone numbers
SELECT p.Patient_ID,
       p.First_Name + N' ' + p.Last_Name AS Patient_Name,
       p.Needed_Blood_Group,
       STRING_AGG(pp.Phone_Number, ', ') AS Phone_Numbers
FROM dbo.Patient p
LEFT JOIN dbo.Patient_Phone pp ON pp.Patient_ID = p.Patient_ID
GROUP BY p.Patient_ID, p.First_Name, p.Last_Name, p.Needed_Blood_Group
ORDER BY p.Patient_ID;

-- 6.12 Dispensing details (Patient + Dispensing + Current Inventory)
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

-- 6.13 Total issued quantity per blood group
SELECT Requested_Blood_Group,
       SUM(Quantity_Issued) AS Total_Issued_ml
FROM dbo.Dispensing
GROUP BY Requested_Blood_Group
ORDER BY Requested_Blood_Group;

-- 6.14 Number of dispensing transactions per patient
SELECT p.Patient_ID,
       p.First_Name + N' ' + p.Last_Name AS Patient_Name,
       COUNT(d.Transaction_ID) AS Transactions_Count
FROM dbo.Patient p
LEFT JOIN dbo.Dispensing d ON d.Patient_ID = p.Patient_ID
GROUP BY p.Patient_ID, p.First_Name, p.Last_Name
ORDER BY p.Patient_ID;

-- 6.15 Total inventory across all blood groups
SELECT SUM(Quantity_ml) AS Total_Inventory_ml
FROM dbo.Inventory;

-- 6.16 Low stock alert (< 500 ml)
SELECT Blood_Group, Quantity_ml AS Available_ml
FROM dbo.Inventory
WHERE Quantity_ml < 500
ORDER BY Quantity_ml;

-- 6.17 Full Reconciliation Report: Donated vs Issued vs Current Inventory
WITH Donated AS (
    SELECT Blood_Group, SUM(Quantity_ml) AS Total_Donated_ml
    FROM dbo.Donation
    GROUP BY Blood_Group
),
Issued AS (
    SELECT Requested_Blood_Group AS Blood_Group, SUM(Quantity_Issued) AS Total_Issued_ml
    FROM dbo.Dispensing
    GROUP BY Requested_Blood_Group
)
SELECT i.Blood_Group,
       COALESCE(dn.Total_Donated_ml, 0) AS Total_Donated_ml,
       COALESCE(iss.Total_Issued_ml, 0) AS Total_Issued_ml,
       i.Quantity_ml                    AS Current_Inventory_ml
FROM dbo.Inventory i
LEFT JOIN Donated dn  ON dn.Blood_Group  = i.Blood_Group
LEFT JOIN Issued  iss ON iss.Blood_Group = i.Blood_Group
ORDER BY i.Blood_Group;
GO

/* =====================================================================
   7. TRANSACTION TESTS (Donation & Dispensing)
   ===================================================================== */

-- 7.1 Donation success test (rolled back to keep sample data balanced)
BEGIN TRANSACTION;
    EXEC dbo.sp_AddDonation @Donation_ID = 9001, @Donor_ID = 1, @Quantity_ml = 450;
    SELECT * FROM dbo.Donation  WHERE Donation_ID = 9001;
    SELECT * FROM dbo.Inventory WHERE Blood_Group = 'A+';
ROLLBACK TRANSACTION;
GO

-- 7.2 Donation failure tests (invalid quantity / nonexistent donor)
BEGIN TRY
    EXEC dbo.sp_AddDonation @Donation_ID = 9002, @Donor_ID = 2, @Quantity_ml = 900;
END TRY
BEGIN CATCH
    PRINT 'Expected donation error: ' + ERROR_MESSAGE();
END CATCH;

BEGIN TRY
    EXEC dbo.sp_AddDonation @Donation_ID = 9003, @Donor_ID = 999, @Quantity_ml = 450;
END TRY
BEGIN CATCH
    PRINT 'Expected donation error: ' + ERROR_MESSAGE();
END CATCH;
GO

-- 7.3 Dispensing success test (rolled back to keep sample data balanced)
BEGIN TRANSACTION;
    EXEC dbo.sp_AddDispensing @Transaction_ID = 9001, @Patient_ID = 1, @Requested_Blood_Group = 'A+', @Quantity_Issued = 50;
    SELECT * FROM dbo.Dispensing WHERE Transaction_ID = 9001;
    SELECT * FROM dbo.Inventory  WHERE Blood_Group = 'A+';
ROLLBACK TRANSACTION;
GO

-- 7.4 Dispensing failure tests
BEGIN TRY
    EXEC dbo.sp_AddDispensing @Transaction_ID = 9002, @Patient_ID = 1, @Requested_Blood_Group = 'A+', @Quantity_Issued = 999999;
END TRY
BEGIN CATCH
    PRINT 'Expected dispensing error: ' + ERROR_MESSAGE();
END CATCH;

BEGIN TRY
    EXEC dbo.sp_AddDispensing @Transaction_ID = 9003, @Patient_ID = 1, @Requested_Blood_Group = 'O+', @Quantity_Issued = 50;
END TRY
BEGIN CATCH
    PRINT 'Expected dispensing error: ' + ERROR_MESSAGE();
END CATCH;
GO