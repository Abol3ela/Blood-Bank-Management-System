/* =====================================================================
   Blood Management System – PART A: Donor & Donation Module
   Platform : Microsoft SQL Server (T-SQL)
   ===================================================================== */

-- CREATE DATABASE BloodBankDB;
-- GO
-- USE BloodBankDB;
-- GO

/* =====================================================================
   1 & 2. TABLES + KEYS & CONSTRAINTS
   ===================================================================== */

-- Drop in reverse dependency order (safe re-run)
IF OBJECT_ID('dbo.Donation',    'U') IS NOT NULL DROP TABLE dbo.Donation;
IF OBJECT_ID('dbo.Donor_Phone', 'U') IS NOT NULL DROP TABLE dbo.Donor_Phone;
IF OBJECT_ID('dbo.Donor',       'U') IS NOT NULL DROP TABLE dbo.Donor;
GO

-- 1) Donor
CREATE TABLE dbo.Donor (
    Donor_ID          INT            NOT NULL,
    First_Name        NVARCHAR(50)   NOT NULL,
    Last_Name         NVARCHAR(50)   NOT NULL,
    Gender            CHAR(1)        NOT NULL,
    Date_Of_Birth     DATE           NOT NULL,
    Blood_Group       VARCHAR(3)     NOT NULL,
    National_ID       CHAR(14)       NOT NULL,
    Email             VARCHAR(100)   NULL,
    Address           NVARCHAR(200)  NULL,
    Registration_Date DATE           NOT NULL CONSTRAINT DF_Donor_RegDate DEFAULT (CAST(GETDATE() AS DATE)),

    CONSTRAINT PK_Donor             PRIMARY KEY (Donor_ID),
    CONSTRAINT UQ_Donor_NationalID  UNIQUE (National_ID),
    CONSTRAINT CK_Donor_Gender      CHECK (Gender IN ('M','F')),
    CONSTRAINT CK_Donor_BloodGroup  CHECK (Blood_Group IN ('A+','A-','B+','B-','AB+','AB-','O+','O-')),
    CONSTRAINT CK_Donor_NationalID  CHECK (LEN(National_ID) = 14 AND National_ID NOT LIKE '%[^0-9]%'),
    CONSTRAINT CK_Donor_Email       CHECK (Email IS NULL OR Email LIKE '%_@_%._%'),
    CONSTRAINT CK_Donor_Age         CHECK (Date_Of_Birth <= DATEADD(YEAR, -18, CAST(GETDATE() AS DATE)))   -- donor must be 18+
);
GO

-- Email is optional but must be unique when provided
CREATE UNIQUE INDEX UQ_Donor_Email ON dbo.Donor(Email) WHERE Email IS NOT NULL;
GO

-- 2) Donor_Phone  (multi-valued attribute: one donor -> many phones)
CREATE TABLE dbo.Donor_Phone (
    Donor_ID      INT          NOT NULL,
    Phone_Number  VARCHAR(11)  NOT NULL,

    CONSTRAINT PK_Donor_Phone       PRIMARY KEY (Donor_ID, Phone_Number),
    CONSTRAINT UQ_Donor_Phone_Num   UNIQUE (Phone_Number),
    CONSTRAINT CK_Donor_Phone_Fmt   CHECK (LEN(Phone_Number) = 11
                                           AND Phone_Number LIKE '01[0125]%'
                                           AND Phone_Number NOT LIKE '%[^0-9]%'),
    CONSTRAINT FK_DonorPhone_Donor  FOREIGN KEY (Donor_ID)
        REFERENCES dbo.Donor(Donor_ID)
        ON UPDATE CASCADE
        ON DELETE CASCADE          -- phones are removed with the donor
);
GO

-- 3) Donation
CREATE TABLE dbo.Donation (
    Donation_ID    INT            NOT NULL,
    Donor_ID       INT            NOT NULL,
    Donation_Date  DATE           NOT NULL CONSTRAINT DF_Donation_Date DEFAULT (CAST(GETDATE() AS DATE)),
    Quantity_ml    INT            NOT NULL,
    Notes          NVARCHAR(200)  NULL,

    CONSTRAINT PK_Donation          PRIMARY KEY (Donation_ID),
    CONSTRAINT CK_Donation_Qty      CHECK (Quantity_ml BETWEEN 200 AND 500),
    CONSTRAINT CK_Donation_Date     CHECK (Donation_Date <= CAST(GETDATE() AS DATE)),
    CONSTRAINT FK_Donation_Donor    FOREIGN KEY (Donor_ID)
        REFERENCES dbo.Donor(Donor_ID)
        ON UPDATE CASCADE
        ON DELETE NO ACTION        -- a donor with donation history cannot be deleted
);
GO

-- Inventory (needed for Task 6). Created only if it does not already exist.
IF OBJECT_ID('dbo.Inventory', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.Inventory (
        Blood_Group   VARCHAR(3)  NOT NULL,
        Quantity_ml   INT         NOT NULL CONSTRAINT DF_Inventory_Qty DEFAULT (0),
        Last_Updated  DATETIME2   NOT NULL CONSTRAINT DF_Inventory_Upd DEFAULT (SYSDATETIME()),

        CONSTRAINT PK_Inventory            PRIMARY KEY (Blood_Group),
        CONSTRAINT CK_Inventory_BloodGroup CHECK (Blood_Group IN ('A+','A-','B+','B-','AB+','AB-','O+','O-')),
        CONSTRAINT CK_Inventory_Qty        CHECK (Quantity_ml >= 0)
    );
END
GO

/* =====================================================================
   3. SAMPLE DATA
   ===================================================================== */

INSERT INTO dbo.Donor (Donor_ID, First_Name, Last_Name, Gender, Date_Of_Birth, Blood_Group, National_ID, Email, Address, Registration_Date)
VALUES
 (1, N'Ahmed',   N'Hassan',  'M', '1990-03-15', 'A+',  '29003150101234', 'ahmed.hassan@mail.com', N'Nasr City, Cairo',   '2025-12-01'),
 (2, N'Mona',    N'Ali',     'F', '1995-07-22', 'O+',  '29507220102345', 'mona.ali@mail.com',     N'Dokki, Giza',        '2025-12-05'),
 (3, N'Omar',    N'Khaled',  'M', '1988-11-05', 'B+',  '28811050103456', 'omar.khaled@mail.com',  N'Smouha, Alexandria', '2026-01-10'),
 (4, N'Sara',    N'Mahmoud', 'F', '1998-01-30', 'AB+', '29801300104567', NULL,                    N'Maadi, Cairo',       '2026-02-14'),
 (5, N'Youssef', N'Adel',    'M', '1992-09-10', 'O-',  '29209100105678', 'youssef.adel@mail.com', N'Heliopolis, Cairo',  '2026-03-01'),
 (6, N'Nour',    N'Ibrahim', 'F', '2000-05-18', 'A-',  '30005180106789', 'nour.ibrahim@mail.com', N'Mansoura',           '2026-04-20'),
 (7, N'Karim',   N'Samir',   'M', '1985-12-01', 'B-',  '28512010107890', NULL,                    N'Tanta',              '2026-05-02'),
 (8, N'Laila',   N'Fathy',   'F', '1993-04-25', 'AB-', '29304250108901', 'laila.fathy@mail.com',  N'6th of October',     '2026-06-15');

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

INSERT INTO dbo.Donation (Donation_ID, Donor_ID, Donation_Date, Quantity_ml, Notes)
VALUES
 (1,  1, '2026-01-10', 450, N'First donation'),
 (2,  2, '2026-01-15', 450, NULL),
 (3,  3, '2026-02-02', 350, NULL),
 (4,  1, '2026-03-20', 450, N'Regular donor'),
 (5,  4, '2026-03-25', 400, NULL),
 (6,  5, '2026-04-05', 450, N'Universal donor'),
 (7,  2, '2026-04-18', 450, NULL),
 (8,  6, '2026-05-07', 300, NULL),
 (9,  7, '2026-05-20', 450, NULL),
 (10, 3, '2026-06-11', 400, NULL);

-- Initial inventory = sum of sample donations per blood group
IF NOT EXISTS (SELECT 1 FROM dbo.Inventory)
    INSERT INTO dbo.Inventory (Blood_Group, Quantity_ml)
    VALUES ('A+', 900), ('A-', 300), ('B+', 750), ('B-', 450),
           ('AB+', 400), ('AB-', 0), ('O+', 900), ('O-', 450);
GO

/* =====================================================================
   4. CRUD OPERATIONS
   ===================================================================== */

-- CREATE: insert a new donor + phone
INSERT INTO dbo.Donor (Donor_ID, First_Name, Last_Name, Gender, Date_Of_Birth, Blood_Group, National_ID, Email, Address)
VALUES (9, N'Hana', N'Mostafa', 'F', '1997-08-12', 'O+', '29708120109012', 'hana.mostafa@mail.com', N'Zamalek, Cairo');

INSERT INTO dbo.Donor_Phone (Donor_ID, Phone_Number) VALUES (9, '01090123456');

-- READ: select donor information
SELECT Donor_ID, First_Name, Last_Name, Blood_Group, Email
FROM dbo.Donor
WHERE Donor_ID = 9;

-- UPDATE: change donor information
UPDATE dbo.Donor
SET    Email   = 'hana.m@mail.com',
       Address = N'New Cairo'
WHERE  Donor_ID = 9;

-- DELETE (allowed): donor 9 has NO donations -> phones are deleted by CASCADE
DELETE FROM dbo.Donor WHERE Donor_ID = 9;

-- DELETE (blocked): donor 1 HAS donations -> FK error 547 (kept as an example)
-- DELETE FROM dbo.Donor WHERE Donor_ID = 1;

-- Safe delete: only delete when the donor has no donation history
DECLARE @DelID INT = 8;
IF NOT EXISTS (SELECT 1 FROM dbo.Donation WHERE Donor_ID = @DelID)
    PRINT 'Donor ' + CAST(@DelID AS VARCHAR) + ' can be deleted (no donations).';
    -- DELETE FROM dbo.Donor WHERE Donor_ID = @DelID;
ELSE
    PRINT 'Donor ' + CAST(@DelID AS VARCHAR) + ' cannot be deleted: has donation history.';
GO

/* =====================================================================
   5. SQL QUERIES
   ===================================================================== */

-- 5.1 Display all donors
SELECT * FROM dbo.Donor;

-- 5.2 Search for a donor by ID
DECLARE @SearchID INT = 3;
SELECT * FROM dbo.Donor WHERE Donor_ID = @SearchID;

-- 5.3 Search for donors by blood group
DECLARE @BG VARCHAR(3) = 'O+';
SELECT Donor_ID, First_Name, Last_Name, Blood_Group
FROM dbo.Donor
WHERE Blood_Group = @BG;

-- 5.4 Donor details with their phone numbers
SELECT d.Donor_ID,
       d.First_Name + N' ' + d.Last_Name AS Donor_Name,
       d.Blood_Group,
       p.Phone_Number
FROM dbo.Donor d
LEFT JOIN dbo.Donor_Phone p ON p.Donor_ID = d.Donor_ID
ORDER BY d.Donor_ID;

-- 5.4 (alternative) one row per donor, phones comma-separated
SELECT d.Donor_ID,
       d.First_Name + N' ' + d.Last_Name AS Donor_Name,
       d.Blood_Group,
       STRING_AGG(p.Phone_Number, ', ') AS Phone_Numbers
FROM dbo.Donor d
LEFT JOIN dbo.Donor_Phone p ON p.Donor_ID = d.Donor_ID
GROUP BY d.Donor_ID, d.First_Name, d.Last_Name, d.Blood_Group;

-- 5.5 Display all donations
SELECT * FROM dbo.Donation ORDER BY Donation_Date;

-- 5.6 Donations made by a specific donor
DECLARE @DonorID INT = 1;
SELECT Donation_ID, Donation_Date, Quantity_ml, Notes
FROM dbo.Donation
WHERE Donor_ID = @DonorID
ORDER BY Donation_Date;

-- 5.7 Donor information with donation history (donors without donations included)
SELECT d.Donor_ID,
       d.First_Name + N' ' + d.Last_Name AS Donor_Name,
       d.Blood_Group,
       dn.Donation_ID,
       dn.Donation_Date,
       dn.Quantity_ml
FROM dbo.Donor d
LEFT JOIN dbo.Donation dn ON dn.Donor_ID = d.Donor_ID
ORDER BY d.Donor_ID, dn.Donation_Date;

-- 5.8 Total donated quantity for each blood group
SELECT d.Blood_Group,
       SUM(dn.Quantity_ml) AS Total_Quantity_ml
FROM dbo.Donation dn
JOIN dbo.Donor d ON d.Donor_ID = dn.Donor_ID
GROUP BY d.Blood_Group
ORDER BY Total_Quantity_ml DESC;

-- 5.9 Number of donations made by each donor (0 for donors with none)
SELECT d.Donor_ID,
       d.First_Name + N' ' + d.Last_Name AS Donor_Name,
       COUNT(dn.Donation_ID) AS Donations_Count
FROM dbo.Donor d
LEFT JOIN dbo.Donation dn ON dn.Donor_ID = d.Donor_ID
GROUP BY d.Donor_ID, d.First_Name, d.Last_Name
ORDER BY Donations_Count DESC;
GO

/* =====================================================================
   6. DONATION TRANSACTION
      Insert donation + update Inventory as ONE unit of work
   ===================================================================== */

IF OBJECT_ID('dbo.sp_AddDonation', 'P') IS NOT NULL DROP PROCEDURE dbo.sp_AddDonation;
GO

CREATE PROCEDURE dbo.sp_AddDonation
    @Donation_ID   INT,
    @Donor_ID      INT,
    @Quantity_ml   INT,
    @Donation_Date DATE          = NULL,
    @Notes         NVARCHAR(200) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;      -- any runtime error rolls back the whole transaction

    DECLARE @Blood_Group VARCHAR(3);

    BEGIN TRY
        BEGIN TRANSACTION;

        -- 1) Validate donor and get blood group
        SELECT @Blood_Group = Blood_Group
        FROM dbo.Donor
        WHERE Donor_ID = @Donor_ID;

        IF @Blood_Group IS NULL
            THROW 50001, 'Donor does not exist.', 1;

        -- 2) Insert the donation
        INSERT INTO dbo.Donation (Donation_ID, Donor_ID, Donation_Date, Quantity_ml, Notes)
        VALUES (@Donation_ID, @Donor_ID,
                ISNULL(@Donation_Date, CAST(GETDATE() AS DATE)),
                @Quantity_ml, @Notes);

        -- 3) Update inventory for the donor's blood group
        UPDATE dbo.Inventory WITH (UPDLOCK, HOLDLOCK)
        SET    Quantity_ml  = Quantity_ml + @Quantity_ml,
               Last_Updated = SYSDATETIME()
        WHERE  Blood_Group  = @Blood_Group;

        -- If the blood group row does not exist yet, create it
        IF @@ROWCOUNT = 0
            INSERT INTO dbo.Inventory (Blood_Group, Quantity_ml)
            VALUES (@Blood_Group, @Quantity_ml);

        COMMIT TRANSACTION;
        PRINT 'Donation saved and inventory updated successfully.';
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        PRINT 'Transaction rolled back: ' + ERROR_MESSAGE();
        THROW;      -- re-raise the original error
    END CATCH
END;
GO

-- ---------- Test the transaction ----------

-- Before
SELECT * FROM dbo.Inventory WHERE Blood_Group = 'A+';

-- Success: donor 1 (A+) donates 450 ml -> Donation inserted AND A+ increased by 450
EXEC dbo.sp_AddDonation @Donation_ID = 11, @Donor_ID = 1, @Quantity_ml = 450, @Notes = N'Walk-in donation';

-- After
SELECT * FROM dbo.Inventory WHERE Blood_Group = 'A+';
SELECT * FROM dbo.Donation  WHERE Donation_ID = 11;

-- Failure: invalid quantity (CHECK fails) -> ROLLBACK, inventory unchanged
BEGIN TRY
    EXEC dbo.sp_AddDonation @Donation_ID = 12, @Donor_ID = 2, @Quantity_ml = 900;
END TRY
BEGIN CATCH
    PRINT 'Expected error: ' + ERROR_MESSAGE();
END CATCH;

-- Failure: donor does not exist -> ROLLBACK
BEGIN TRY
    EXEC dbo.sp_AddDonation @Donation_ID = 13, @Donor_ID = 999, @Quantity_ml = 450;
END TRY
BEGIN CATCH
    PRINT 'Expected error: ' + ERROR_MESSAGE();
END CATCH;

-- Confirm no rows were added by the failed attempts
SELECT * FROM dbo.Donation WHERE Donation_ID IN (12, 13);
GO
