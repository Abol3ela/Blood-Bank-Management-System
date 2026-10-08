CREATE DATABASE PharmacyDB;
GO

USE PharmacyDB;
GO

CREATE TABLE Categories (
    category_id INT IDENTITY(1,1) PRIMARY KEY,
    category_name NVARCHAR(100) NOT NULL,
    description NVARCHAR(MAX) NULL
);
GO

CREATE TABLE Suppliers (
    supplier_id INT IDENTITY(1,1) PRIMARY KEY,
    company_name NVARCHAR(150) NOT NULL,
    contact_phone NVARCHAR(50) NULL,
    address NVARCHAR(255) NULL
);
GO

CREATE TABLE Employees (
    employee_id INT IDENTITY(1,1) PRIMARY KEY,
    full_name NVARCHAR(150) NOT NULL,
    role NVARCHAR(50) NOT NULL,
    shift_type NVARCHAR(50) NULL
);
GO

CREATE TABLE Products (
    product_id INT IDENTITY(1,1) PRIMARY KEY,
    barcode NVARCHAR(100) UNIQUE NOT NULL,
    commercial_name NVARCHAR(150) NOT NULL,
    scientific_name NVARCHAR(150) NULL,
    category_id INT NULL,
    supplier_id INT NULL,
    price DECIMAL(10, 2) NOT NULL,
    stock_quantity INT NOT NULL DEFAULT 0,
    expiry_date DATE NOT NULL,
    CONSTRAINT FK_Products_Categories FOREIGN KEY (category_id) 
        REFERENCES Categories(category_id) ON DELETE SET NULL,
    CONSTRAINT FK_Products_Suppliers FOREIGN KEY (supplier_id) 
        REFERENCES Suppliers(supplier_id) ON DELETE SET NULL
);
GO

CREATE TABLE Invoices (
    invoice_id INT IDENTITY(1,1) PRIMARY KEY,
    employee_id INT NULL,
    created_at DATETIME NOT NULL DEFAULT GETDATE(),
    total_amount DECIMAL(18, 2) NOT NULL DEFAULT 0,
    CONSTRAINT FK_Invoices_Employees FOREIGN KEY (employee_id) 
        REFERENCES Employees(employee_id) ON DELETE SET NULL
);
GO

CREATE TABLE Invoice_Items (
    item_id INT IDENTITY(1,1) PRIMARY KEY,
    invoice_id INT NOT NULL,
    product_id INT NOT NULL,
    quantity INT NOT NULL,
    unit_price DECIMAL(10, 2) NOT NULL,
    subtotal AS (quantity * unit_price), 
    CONSTRAINT FK_InvoiceItems_Invoices FOREIGN KEY (invoice_id) 
        REFERENCES Invoices(invoice_id) ON DELETE CASCADE,
    CONSTRAINT FK_InvoiceItems_Products FOREIGN KEY (product_id) 
        REFERENCES Products(product_id)
);
GO