/* =====================================================================
   Blood Management System - PART B: Patient & Dispensing Module
   Platform: Microsoft SQL Server (T-SQL)
   ===================================================================== */

USE BloodManagementSystem_PartB_Test;
GO

/* =====================================================================
   1. CHECK SHARED INVENTORY
   ===================================================================== */

IF OBJECT_ID('dbo.Inventory', 'U') IS NULL
    THROW 50001, 'Inventory table is missing. Run Part A first.', 1;
GO

/* =====================================================================
   2. CREATE PATIENT TABLE
   ===================================================================== */

IF OBJECT_ID('dbo.Patient', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.Patient
    (
        Patient_ID         INT         NOT NULL,
        First_Name         VARCHAR(50) NOT NULL,
        Last_Name          VARCHAR(50) NOT NULL,
        DOB                DATE        NOT NULL,
        Gender             VARCHAR(10) NOT NULL,
        Needed_Blood_Group VARCHAR(3)  NOT NULL,

        CONSTRAINT PK_Patient
            PRIMARY KEY (Patient_ID),

        CONSTRAINT CK_Patient_Gender
            CHECK (Gender IN ('Male', 'Female')),

        CONSTRAINT CK_Patient_Blood_Group
            CHECK (Needed_Blood_Group IN
            ('A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-')),

        CONSTRAINT CK_Patient_DOB
            CHECK (DOB <= CAST(GETDATE() AS DATE))
    );
END;
GO

/* =====================================================================
   3. CREATE PATIENT_PHONE TABLE
   ===================================================================== */

IF OBJECT_ID('dbo.Patient_Phone', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.Patient_Phone
    (
        Patient_ID INT         NOT NULL,
        Phone      VARCHAR(11) NOT NULL,

        CONSTRAINT PK_Patient_Phone
            PRIMARY KEY (Patient_ID, Phone),

        CONSTRAINT UQ_Patient_Phone
            UNIQUE (Phone),

        CONSTRAINT CK_PatientPhone_Format
            CHECK
            (
                LEN(Phone) = 11
                AND Phone LIKE '01[0125]%'
                AND Phone NOT LIKE '%[^0-9]%'
            ),

        CONSTRAINT FK_PatientPhone_Patient
            FOREIGN KEY (Patient_ID)
            REFERENCES dbo.Patient(Patient_ID)
            ON DELETE CASCADE
    );
END;
GO

/* =====================================================================
   4. CREATE DISPENSING TABLE
   ===================================================================== */

IF OBJECT_ID('dbo.Dispensing', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.Dispensing
    (
        Transaction_ID INT NOT NULL,

        Transaction_Date DATE NOT NULL
            CONSTRAINT DF_Dispensing_Date
            DEFAULT (CAST(GETDATE() AS DATE)),

        Requested_Blood_Group VARCHAR(3) NOT NULL,
        Quantity_Issued       INT        NOT NULL,
        Patient_ID            INT        NOT NULL,

        CONSTRAINT PK_Dispensing
            PRIMARY KEY (Transaction_ID),

        CONSTRAINT FK_Dispensing_Patient
            FOREIGN KEY (Patient_ID)
            REFERENCES dbo.Patient(Patient_ID)
            ON DELETE NO ACTION,

        CONSTRAINT FK_Dispensing_Inventory
            FOREIGN KEY (Requested_Blood_Group)
            REFERENCES dbo.Inventory(Blood_Group),

        CONSTRAINT CK_Dispensing_Blood_Group
            CHECK (Requested_Blood_Group IN
            ('A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-')),

        CONSTRAINT CK_Dispensing_Quantity
            CHECK (Quantity_Issued > 0),

        CONSTRAINT CK_Dispensing_Date
            CHECK (Transaction_Date <= CAST(GETDATE() AS DATE))
    );
END;
GO

/* =====================================================================
   4.1 ADD MISSING CHECK CONSTRAINTS TO EXISTING TABLES
   These checks are also added when the tables already existed before
   this script was run. Phone may remain VARCHAR(20); that is acceptable.
   ===================================================================== */

IF NOT EXISTS
(
    SELECT 1
    FROM sys.check_constraints
    WHERE name = 'CK_Patient_DOB'
      AND parent_object_id = OBJECT_ID('dbo.Patient')
)
BEGIN
    ALTER TABLE dbo.Patient
    ADD CONSTRAINT CK_Patient_DOB
    CHECK (DOB <= CAST(GETDATE() AS DATE));
END;

IF NOT EXISTS
(
    SELECT 1
    FROM sys.check_constraints
    WHERE name = 'CK_PatientPhone_Format'
      AND parent_object_id = OBJECT_ID('dbo.Patient_Phone')
)
BEGIN
    ALTER TABLE dbo.Patient_Phone
    ADD CONSTRAINT CK_PatientPhone_Format
    CHECK
    (
        LEN(Phone) = 11
        AND Phone LIKE '01[0125]%'
        AND Phone NOT LIKE '%[^0-9]%'
    );
END;

IF NOT EXISTS
(
    SELECT 1
    FROM sys.check_constraints
    WHERE name = 'CK_Dispensing_Date'
      AND parent_object_id = OBJECT_ID('dbo.Dispensing')
)
BEGIN
    ALTER TABLE dbo.Dispensing
    ADD CONSTRAINT CK_Dispensing_Date
    CHECK (Transaction_Date <= CAST(GETDATE() AS DATE));
END;
GO

/* =====================================================================
   5. INSERT / UPDATE SAMPLE PATIENTS
   Existing sample IDs are updated to the latest agreed values.
   Missing sample IDs are inserted.
   ===================================================================== */

-- Patient 1: Ahmed Ali
IF EXISTS (SELECT 1 FROM dbo.Patient WHERE Patient_ID = 1)
    UPDATE dbo.Patient
    SET First_Name = 'Ahmed', Last_Name = 'Ali',
        DOB = '1990-05-12', Gender = 'Male',
        Needed_Blood_Group = 'A+'
    WHERE Patient_ID = 1;
ELSE
    INSERT INTO dbo.Patient
    (Patient_ID, First_Name, Last_Name, DOB, Gender, Needed_Blood_Group)
    VALUES (1, 'Ahmed', 'Ali', '1990-05-12', 'Male', 'A+');

-- Patient 2: Mona Hassan
IF EXISTS (SELECT 1 FROM dbo.Patient WHERE Patient_ID = 2)
    UPDATE dbo.Patient
    SET First_Name = 'Mona', Last_Name = 'Hassan',
        DOB = '1985-09-20', Gender = 'Female',
        Needed_Blood_Group = 'O+'
    WHERE Patient_ID = 2;
ELSE
    INSERT INTO dbo.Patient
    (Patient_ID, First_Name, Last_Name, DOB, Gender, Needed_Blood_Group)
    VALUES (2, 'Mona', 'Hassan', '1985-09-20', 'Female', 'O+');

-- Patient 3: Omar Mahmoud
IF EXISTS (SELECT 1 FROM dbo.Patient WHERE Patient_ID = 3)
    UPDATE dbo.Patient
    SET First_Name = 'Omar', Last_Name = 'Mahmoud',
        DOB = '2000-02-15', Gender = 'Male',
        Needed_Blood_Group = 'B+'
    WHERE Patient_ID = 3;
ELSE
    INSERT INTO dbo.Patient
    (Patient_ID, First_Name, Last_Name, DOB, Gender, Needed_Blood_Group)
    VALUES (3, 'Omar', 'Mahmoud', '2000-02-15', 'Male', 'B+');

-- Patient 4: Sara Ibrahim
IF EXISTS (SELECT 1 FROM dbo.Patient WHERE Patient_ID = 4)
    UPDATE dbo.Patient
    SET First_Name = 'Sara', Last_Name = 'Ibrahim',
        DOB = '1995-11-08', Gender = 'Female',
        Needed_Blood_Group = 'AB+'
    WHERE Patient_ID = 4;
ELSE
    INSERT INTO dbo.Patient
    (Patient_ID, First_Name, Last_Name, DOB, Gender, Needed_Blood_Group)
    VALUES (4, 'Sara', 'Ibrahim', '1995-11-08', 'Female', 'AB+');

-- Patient 5: Youssef Khaled
IF EXISTS (SELECT 1 FROM dbo.Patient WHERE Patient_ID = 5)
    UPDATE dbo.Patient
    SET First_Name = 'Youssef', Last_Name = 'Khaled',
        DOB = '1978-07-25', Gender = 'Male',
        Needed_Blood_Group = 'O-'
    WHERE Patient_ID = 5;
ELSE
    INSERT INTO dbo.Patient
    (Patient_ID, First_Name, Last_Name, DOB, Gender, Needed_Blood_Group)
    VALUES (5, 'Youssef', 'Khaled', '1978-07-25', 'Male', 'O-');
GO

/* =====================================================================
   6. INSERT LATEST PATIENT PHONE NUMBERS
   Remove only the outdated sample numbers from the earlier draft.
   ===================================================================== */

DELETE FROM dbo.Patient_Phone
WHERE (Patient_ID = 2 AND Phone = '01098765432')
   OR (Patient_ID = 3 AND Phone = '01234567890')
   OR (Patient_ID = 4 AND Phone = '01198765432')
   OR (Patient_ID = 5 AND Phone = '01055556666');

IF NOT EXISTS (SELECT 1 FROM dbo.Patient_Phone WHERE Patient_ID = 1 AND Phone = '01012345678')
    INSERT INTO dbo.Patient_Phone (Patient_ID, Phone) VALUES (1, '01012345678');

IF NOT EXISTS (SELECT 1 FROM dbo.Patient_Phone WHERE Patient_ID = 1 AND Phone = '01112345678')
    INSERT INTO dbo.Patient_Phone (Patient_ID, Phone) VALUES (1, '01112345678');

IF NOT EXISTS (SELECT 1 FROM dbo.Patient_Phone WHERE Patient_ID = 2 AND Phone = '01223456789')
    INSERT INTO dbo.Patient_Phone (Patient_ID, Phone) VALUES (2, '01223456789');

IF NOT EXISTS (SELECT 1 FROM dbo.Patient_Phone WHERE Patient_ID = 3 AND Phone = '01034567890')
    INSERT INTO dbo.Patient_Phone (Patient_ID, Phone) VALUES (3, '01034567890');

IF NOT EXISTS (SELECT 1 FROM dbo.Patient_Phone WHERE Patient_ID = 4 AND Phone = '01145678901')
    INSERT INTO dbo.Patient_Phone (Patient_ID, Phone) VALUES (4, '01145678901');

IF NOT EXISTS (SELECT 1 FROM dbo.Patient_Phone WHERE Patient_ID = 5 AND Phone = '01256789012')
    INSERT INTO dbo.Patient_Phone (Patient_ID, Phone) VALUES (5, '01256789012');
GO

/* =====================================================================
   7. DISPENSING TRANSACTION PROCEDURE
   - Checks patient existence.
   - Checks requested blood group matches the patient's needed group.
   - Checks available inventory.
   - Accepts an optional transaction date.
   - Inserts the transaction and decreases inventory atomically.
   ===================================================================== */

CREATE OR ALTER PROCEDURE dbo.sp_AddDispensing
    @Transaction_ID        INT,
    @Patient_ID            INT,
    @Requested_Blood_Group VARCHAR(3),
    @Quantity_Issued       INT,
    @Transaction_Date      DATE = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @Available_Quantity INT;
    DECLARE @Patient_Blood_Group VARCHAR(3);

    BEGIN TRY
        BEGIN TRANSACTION;

        IF @Quantity_Issued <= 0
            THROW 50011, 'Quantity must be greater than zero.', 1;

        SELECT @Patient_Blood_Group = Needed_Blood_Group
        FROM dbo.Patient
        WHERE Patient_ID = @Patient_ID;

        IF @Patient_Blood_Group IS NULL
            THROW 50012, 'Patient does not exist.', 1;

        IF @Requested_Blood_Group <> @Patient_Blood_Group
            THROW 50013, 'Requested blood group does not match the patient required blood group.', 1;

        IF @Transaction_Date IS NULL
            SET @Transaction_Date = CAST(GETDATE() AS DATE);

        IF @Transaction_Date > CAST(GETDATE() AS DATE)
            THROW 50014, 'Transaction date cannot be in the future.', 1;

        SELECT @Available_Quantity = Total_Quantity
        FROM dbo.Inventory WITH (UPDLOCK, HOLDLOCK)
        WHERE Blood_Group = @Requested_Blood_Group;

        IF @Available_Quantity IS NULL
            THROW 50015, 'Blood group not found in Inventory.', 1;

        IF @Available_Quantity < @Quantity_Issued
            THROW 50016, 'Insufficient blood quantity in Inventory.', 1;

        INSERT INTO dbo.Dispensing
        (
            Transaction_ID,
            Transaction_Date,
            Patient_ID,
            Requested_Blood_Group,
            Quantity_Issued
        )
        VALUES
        (
            @Transaction_ID,
            @Transaction_Date,
            @Patient_ID,
            @Requested_Blood_Group,
            @Quantity_Issued
        );

        UPDATE dbo.Inventory
        SET Total_Quantity = Total_Quantity - @Quantity_Issued
        WHERE Blood_Group = @Requested_Blood_Group;

        COMMIT TRANSACTION;
        PRINT 'Dispensing completed successfully.';
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        PRINT 'Dispensing failed: ' + ERROR_MESSAGE();
        THROW;
    END CATCH
END;
GO

/* =====================================================================
   8. INSERT SAMPLE DISPENSING TRANSACTIONS
   Quantities are in ml. The procedure handles inventory updates.
   Sample transactions are inserted only once.
   ===================================================================== */

IF NOT EXISTS (SELECT 1 FROM dbo.Dispensing WHERE Transaction_ID = 1)
BEGIN
    EXEC dbo.sp_AddDispensing
        @Transaction_ID = 1,
        @Patient_ID = 1,
        @Requested_Blood_Group = 'A+',
        @Quantity_Issued = 200,
        @Transaction_Date = '2026-11-15';
END;

IF NOT EXISTS (SELECT 1 FROM dbo.Dispensing WHERE Transaction_ID = 2)
BEGIN
    EXEC dbo.sp_AddDispensing
        @Transaction_ID = 2,
        @Patient_ID = 2,
        @Requested_Blood_Group = 'O+',
        @Quantity_Issued = 250,
        @Transaction_Date = '2026-11-16';
END;

IF NOT EXISTS (SELECT 1 FROM dbo.Dispensing WHERE Transaction_ID = 3)
BEGIN
    EXEC dbo.sp_AddDispensing
        @Transaction_ID = 3,
        @Patient_ID = 3,
        @Requested_Blood_Group = 'B+',
        @Quantity_Issued = 150,
        @Transaction_Date = '2026-11-17';
END;

-- Transaction 4 gives Patient 1 a second dispensing record for demonstration.
IF NOT EXISTS (SELECT 1 FROM dbo.Dispensing WHERE Transaction_ID = 4)
BEGIN
    EXEC dbo.sp_AddDispensing
        @Transaction_ID = 4,
        @Patient_ID = 1,
        @Requested_Blood_Group = 'A+',
        @Quantity_Issued = 250,
        @Transaction_Date = '2026-11-20';
END;
GO

/* =====================================================================
   9. CRUD OPERATIONS
   Demonstration is rolled back so no extra patient remains.
   ===================================================================== */

BEGIN TRANSACTION;

-- CREATE
INSERT INTO dbo.Patient
(Patient_ID, First_Name, Last_Name, DOB, Gender, Needed_Blood_Group)
VALUES
(9999, 'Test', 'Patient', '2000-01-01', 'Male', 'A+');

INSERT INTO dbo.Patient_Phone (Patient_ID, Phone)
VALUES (9999, '01099998888');

-- READ
SELECT *
FROM dbo.Patient
WHERE Patient_ID = 9999;

SELECT *
FROM dbo.Patient_Phone
WHERE Patient_ID = 9999;

-- UPDATE
UPDATE dbo.Patient
SET Needed_Blood_Group = 'O+'
WHERE Patient_ID = 9999;

SELECT *
FROM dbo.Patient
WHERE Patient_ID = 9999;

-- DELETE: phone is also deleted because of ON DELETE CASCADE
DELETE FROM dbo.Patient
WHERE Patient_ID = 9999;

-- Verify that the phone row was deleted automatically by ON DELETE CASCADE.
-- Expected result: zero rows.
SELECT *
FROM dbo.Patient_Phone
WHERE Patient_ID = 9999;

-- Roll back the demonstration
ROLLBACK TRANSACTION;
GO

/* =====================================================================
   10. TEST DELETE RESTRICTION
   A patient with dispensing history cannot be deleted (FK NO ACTION).
   The expected failure is caught and rolled back.
   ===================================================================== */

BEGIN TRANSACTION;

BEGIN TRY
    DELETE FROM dbo.Patient
    WHERE Patient_ID = 1;

    PRINT 'Unexpected: patient with dispensing history was deleted.';
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;

    PRINT 'Expected delete restriction: ' + ERROR_MESSAGE();
END CATCH;
GO

/* =====================================================================
   11. SQL QUERIES
   ===================================================================== */

-- 11.1 Display all patients
SELECT *
FROM dbo.Patient
ORDER BY Patient_ID;

-- 11.2 Display all patient phone numbers
SELECT *
FROM dbo.Patient_Phone
ORDER BY Patient_ID;

-- 11.3 Search for a patient by ID
DECLARE @SearchPatientID INT = 1;

SELECT *
FROM dbo.Patient
WHERE Patient_ID = @SearchPatientID;

-- 11.4 Search patients by required blood group
DECLARE @RequiredBloodGroup VARCHAR(3) = 'A+';

SELECT *
FROM dbo.Patient
WHERE Needed_Blood_Group = @RequiredBloodGroup;

-- 11.5 Patient details with phone numbers
SELECT
    P.Patient_ID,
    P.First_Name,
    P.Last_Name,
    P.Needed_Blood_Group,
    PP.Phone
FROM dbo.Patient AS P
LEFT JOIN dbo.Patient_Phone AS PP
    ON P.Patient_ID = PP.Patient_ID
ORDER BY P.Patient_ID;

-- 11.6 Display all dispensing transactions
SELECT *
FROM dbo.Dispensing
ORDER BY Transaction_Date, Transaction_ID;

-- 11.7 Complete dispensing details: Patient + Dispensing + Inventory
SELECT
    D.Transaction_ID,
    D.Transaction_Date,
    P.Patient_ID,
    P.First_Name,
    P.Last_Name,
    P.Needed_Blood_Group,
    D.Requested_Blood_Group,
    D.Quantity_Issued,
    I.Total_Quantity AS Current_Available_Quantity_ml
FROM dbo.Dispensing AS D
INNER JOIN dbo.Patient AS P
    ON D.Patient_ID = P.Patient_ID
INNER JOIN dbo.Inventory AS I
    ON D.Requested_Blood_Group = I.Blood_Group
ORDER BY D.Transaction_ID;

-- 11.8 Total issued quantity for each blood group
SELECT
    Requested_Blood_Group,
    SUM(Quantity_Issued) AS Total_Issued_ml
FROM dbo.Dispensing
GROUP BY Requested_Blood_Group
ORDER BY Requested_Blood_Group;

-- 11.9 Number of dispensing transactions for each patient
SELECT
    P.Patient_ID,
    P.First_Name,
    P.Last_Name,
    COUNT(D.Transaction_ID) AS Transactions_Count
FROM dbo.Patient AS P
LEFT JOIN dbo.Dispensing AS D
    ON P.Patient_ID = D.Patient_ID
GROUP BY
    P.Patient_ID,
    P.First_Name,
    P.Last_Name
ORDER BY P.Patient_ID;

-- 11.10 Total inventory across all blood groups
SELECT
    SUM(Total_Quantity) AS Total_Inventory_ml
FROM dbo.Inventory;

-- 11.11 Low stock: blood groups with less than 500 ml available
SELECT
    Blood_Group,
    Total_Quantity AS Available_Quantity_ml
FROM dbo.Inventory
WHERE Total_Quantity < 500
ORDER BY Total_Quantity;

-- 11.12 Donated vs issued quantities by blood group
;WITH Donated AS
(
    SELECT
        Don.Blood_Group,
        SUM(DN.Quantity_ml) AS Total_Donated_ml
    FROM dbo.Donation AS DN
    INNER JOIN dbo.Donor AS Don
        ON DN.Donor_ID = Don.Donor_ID
    GROUP BY Don.Blood_Group
),
Issued AS
(
    SELECT
        Requested_Blood_Group AS Blood_Group,
        SUM(Quantity_Issued) AS Total_Issued_ml
    FROM dbo.Dispensing
    GROUP BY Requested_Blood_Group
)
SELECT
    I.Blood_Group,
    COALESCE(D.Total_Donated_ml, 0) AS Total_Donated_ml,
    COALESCE(ISD.Total_Issued_ml, 0) AS Total_Issued_ml,
    I.Total_Quantity AS Current_Inventory_ml,
    COALESCE(D.Total_Donated_ml, 0)
      - COALESCE(ISD.Total_Issued_ml, 0) AS Expected_Inventory_ml
FROM dbo.Inventory AS I
LEFT JOIN Donated AS D
    ON I.Blood_Group = D.Blood_Group
LEFT JOIN Issued AS ISD
    ON I.Blood_Group = ISD.Blood_Group
ORDER BY I.Blood_Group;

-- 11.13 Dispensing records for a specific patient
DECLARE @PatientID INT = 1;

SELECT *
FROM dbo.Dispensing
WHERE Patient_ID = @PatientID
ORDER BY Transaction_Date, Transaction_ID;

-- 11.14 Patient information with dispensing history
-- LEFT JOIN keeps patients who have no dispensing transactions.
SELECT
    P.Patient_ID,
    P.First_Name,
    P.Last_Name,
    D.Transaction_ID,
    D.Transaction_Date,
    D.Requested_Blood_Group,
    D.Quantity_Issued
FROM dbo.Patient AS P
LEFT JOIN dbo.Dispensing AS D
    ON P.Patient_ID = D.Patient_ID
ORDER BY P.Patient_ID, D.Transaction_ID;
GO

/* =====================================================================
   12. TEST THE DISPENSING PROCEDURE
   Successful test is rolled back after checking the results.
   ===================================================================== */

-- Check A+ inventory before the test
SELECT *
FROM dbo.Inventory
WHERE Blood_Group = 'A+';

BEGIN TRANSACTION;

EXEC dbo.sp_AddDispensing
    @Transaction_ID = 9001,
    @Patient_ID = 1,
    @Requested_Blood_Group = 'A+',
    @Quantity_Issued = 50,
    @Transaction_Date = '2026-11-20';

-- The transaction should appear and inventory should decrease by 50 ml
SELECT *
FROM dbo.Dispensing
WHERE Transaction_ID = 9001;

SELECT *
FROM dbo.Inventory
WHERE Blood_Group = 'A+';

-- Undo the successful test
ROLLBACK TRANSACTION;
GO

/* =====================================================================
   13. TEST FAILURE CASES
   Each failure should be caught; no test row should remain.
   ===================================================================== */

-- Failure 1: quantity exceeds available inventory
BEGIN TRY
    EXEC dbo.sp_AddDispensing
        @Transaction_ID = 9002,
        @Patient_ID = 1,
        @Requested_Blood_Group = 'A+',
        @Quantity_Issued = 999999,
        @Transaction_Date = '2026-11-20';
END TRY
BEGIN CATCH
    PRINT 'Expected insufficient-inventory error: ' + ERROR_MESSAGE();
END CATCH;
GO

-- Failure 2: patient does not exist
BEGIN TRY
    EXEC dbo.sp_AddDispensing
        @Transaction_ID = 9003,
        @Patient_ID = 99999,
        @Requested_Blood_Group = 'A+',
        @Quantity_Issued = 1,
        @Transaction_Date = '2026-11-20';
END TRY
BEGIN CATCH
    PRINT 'Expected missing-patient error: ' + ERROR_MESSAGE();
END CATCH;
GO

-- Failure 3: invalid quantity
BEGIN TRY
    EXEC dbo.sp_AddDispensing
        @Transaction_ID = 9004,
        @Patient_ID = 1,
        @Requested_Blood_Group = 'A+',
        @Quantity_Issued = 0,
        @Transaction_Date = '2026-11-20';
END TRY
BEGIN CATCH
    PRINT 'Expected invalid-quantity error: ' + ERROR_MESSAGE();
END CATCH;
GO

-- Failure 4: requested blood group does not match patient's needed group
BEGIN TRY
    EXEC dbo.sp_AddDispensing
        @Transaction_ID = 9005,
        @Patient_ID = 1,
        @Requested_Blood_Group = 'O+',
        @Quantity_Issued = 50,
        @Transaction_Date = '2026-11-20';
END TRY
BEGIN CATCH
    PRINT 'Expected blood-group mismatch error: ' + ERROR_MESSAGE();
END CATCH;
GO

-- Failure 5: future transaction date
BEGIN TRY
    EXEC dbo.sp_AddDispensing
        @Transaction_ID = 9006,
        @Patient_ID = 1,
        @Requested_Blood_Group = 'A+',
        @Quantity_Issued = 50,
        @Transaction_Date = '2099-01-01';
END TRY
BEGIN CATCH
    PRINT 'Expected future-date error: ' + ERROR_MESSAGE();
END CATCH;
GO

/* =====================================================================
   14. FINAL VERIFICATION
   ===================================================================== */

-- Verify patient count
SELECT COUNT(*) AS Total_Patients
FROM dbo.Patient;

-- Verify patient phone count
SELECT COUNT(*) AS Total_Patient_Phones
FROM dbo.Patient_Phone;

-- Verify dispensing transaction count
SELECT COUNT(*) AS Total_Dispensing_Transactions
FROM dbo.Dispensing;

-- Verify all patients and their latest details
SELECT *
FROM dbo.Patient
ORDER BY Patient_ID;

-- Verify all patient phone numbers
SELECT *
FROM dbo.Patient_Phone
ORDER BY Patient_ID;

-- Verify inventory
SELECT *
FROM dbo.Inventory
ORDER BY Blood_Group;

-- Verify that no temporary procedure-test rows remain
SELECT *
FROM dbo.Dispensing
WHERE Transaction_ID BETWEEN 9001 AND 9006;

-- Verify stored procedure
SELECT name AS Procedure_Name
FROM sys.procedures
WHERE name = 'sp_AddDispensing';

-- Verify Part B tables
SELECT TABLE_NAME
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_SCHEMA = 'dbo'
  AND TABLE_NAME IN
  (
      'Patient',
      'Patient_Phone',
      'Dispensing',
      'Inventory'
  )
ORDER BY TABLE_NAME;

-- Verify Part B foreign keys
SELECT name AS Foreign_Key_Name
FROM sys.foreign_keys
WHERE name IN
(
    'FK_PatientPhone_Patient',
    'FK_Dispensing_Patient',
    'FK_Dispensing_Inventory'
)
ORDER BY name;
GO

/* =====================================================================
   END OF PART B
   ===================================================================== */
