
/*
=========================================================
PROJECT: RETAIL INVENTORY MANAGEMENT
DATABASE: Inventory
FILE: schema.sql

PURPOSE:
1. Create the database.
2. Create normalized tables.
3. Define primary and foreign keys.
4. Define UNIQUE, CHECK and DEFAULT constraints.
5. Define referential actions.
6. Create a SEQUENCE for purchase-order numbers.
=========================================================
*/

-- Create database
CREATE DATABASE Inventory

-- Switch to Inventory database
USE Inventory


/*
=========================================================
TABLE 1: CATEGORY
Stores product categories.
=========================================================
*/

CREATE TABLE Category
(
    CategoryID INT IDENTITY(1,1) NOT NULL,

    CategoryName VARCHAR(100) NOT NULL,

    CONSTRAINT PK_Category
        PRIMARY KEY (CategoryID),

    CONSTRAINT UQ_Category_CategoryName
        UNIQUE (CategoryName)
)


/*
=========================================================
TABLE 2: SUPPLIER
Stores supplier information.
=========================================================
*/

CREATE TABLE Supplier
(
    SupplierID INT IDENTITY(1,1) NOT NULL,

    SupplierName VARCHAR(100) NOT NULL,

    SupplierPhone VARCHAR(15) NOT NULL,

    CONSTRAINT PK_Supplier
        PRIMARY KEY (SupplierID),

    CONSTRAINT UQ_Supplier_SupplierName
        UNIQUE (SupplierName)
)


/*
=========================================================
TABLE 3: WAREHOUSE
Stores warehouse information.
=========================================================
*/

CREATE TABLE Warehouse
(
    WarehouseID INT IDENTITY(1,1) NOT NULL,

    WarehouseName VARCHAR(100) NOT NULL,

    CONSTRAINT PK_Warehouse
        PRIMARY KEY (WarehouseID),

    CONSTRAINT UQ_Warehouse_WarehouseName
        UNIQUE (WarehouseName)
)


/*
=========================================================
TABLE 4: PRODUCT
Stores product information.

CategoryID references Category.
SupplierID references Supplier.
=========================================================
*/

CREATE TABLE Product
(
    ProductID INT IDENTITY(1,1) NOT NULL,

    SKU VARCHAR(30) NOT NULL,

    ProductName VARCHAR(100) NOT NULL,

    CategoryID INT NOT NULL,

    SupplierID INT NOT NULL,

    CONSTRAINT PK_Product
        PRIMARY KEY (ProductID),

    CONSTRAINT UQ_Product_SKU
        UNIQUE (SKU),

    CONSTRAINT FK_Product_Category
        FOREIGN KEY (CategoryID)
        REFERENCES Category(CategoryID)
        ON DELETE NO ACTION
        ON UPDATE CASCADE,

    CONSTRAINT FK_Product_Supplier
        FOREIGN KEY (SupplierID)
        REFERENCES Supplier(SupplierID)
        ON DELETE NO ACTION
        ON UPDATE CASCADE
)


/*
=========================================================
TABLE 5: STOCK
Stores product quantities in individual warehouses.

Composite primary key:
(ProductID, WarehouseID)

Quantity cannot be negative.
ReorderLevel cannot be negative.
=========================================================
*/

CREATE TABLE Stock
(
    ProductID INT NOT NULL,

    WarehouseID INT NOT NULL,

    Quantity INT NOT NULL
        CONSTRAINT DF_Stock_Quantity DEFAULT (0),

    ReorderLevel INT NOT NULL
        CONSTRAINT DF_Stock_ReorderLevel DEFAULT (10),

    CONSTRAINT PK_Stock
        PRIMARY KEY (ProductID, WarehouseID),

    CONSTRAINT CK_Stock_Quantity
        CHECK (Quantity >= 0),

    CONSTRAINT CK_Stock_ReorderLevel
        CHECK (ReorderLevel >= 0),

    CONSTRAINT FK_Stock_Product
        FOREIGN KEY (ProductID)
        REFERENCES Product(ProductID)
        ON DELETE CASCADE
        ON UPDATE CASCADE,

    CONSTRAINT FK_Stock_Warehouse
        FOREIGN KEY (WarehouseID)
        REFERENCES Warehouse(WarehouseID)
        ON DELETE NO ACTION
        ON UPDATE CASCADE
)


/*
=========================================================
TASK 3: SEQUENCE
Generates purchase-order numbers.

First value: 1001
Increment: 1
=========================================================
*/

CREATE SEQUENCE PurchaseOrderSequence
    AS INT
    START WITH 1001
    INCREMENT BY 1


/*
=========================================================
TABLE 6: PURCHASE ORDER
Stores purchase-order information.

PurchaseOrderID uses IDENTITY.
PurchaseOrderNumber uses SEQUENCE.
=========================================================
*/

CREATE TABLE PurchaseOrder
(
    PurchaseOrderID INT IDENTITY(1,1) NOT NULL,

    PurchaseOrderNumber INT NOT NULL,

    SupplierID INT NOT NULL,

    OrderDate DATE NOT NULL
        CONSTRAINT DF_PurchaseOrder_OrderDate
        DEFAULT (GETDATE()),

    CONSTRAINT PK_PurchaseOrder
        PRIMARY KEY (PurchaseOrderID),

    CONSTRAINT UQ_PurchaseOrder_Number
        UNIQUE (PurchaseOrderNumber),

    CONSTRAINT FK_PurchaseOrder_Supplier
        FOREIGN KEY (SupplierID)
        REFERENCES Supplier(SupplierID)
        ON DELETE NO ACTION
        ON UPDATE CASCADE
)



/*
=========================================================
PROJECT: RETAIL INVENTORY MANAGEMENT
FILE: seed_data.sql

PURPOSE:
1. Insert at least 10 records into every table.
2. Demonstrate four deliberately failing INSERT statements.
3. Verify inserted data.
=========================================================
*/

USE Inventory


/*
=========================================================
1. INSERT CATEGORY DATA
=========================================================
*/

INSERT INTO Category (CategoryName)
VALUES
('Electronics'),
('Furniture'),
('Clothing'),
('Groceries'),
('Stationery'),
('Footwear'),
('Appliances'),
('Sports'),
('Toys'),
('Accessories');



/*
=========================================================
2. INSERT SUPPLIER DATA
=========================================================
*/

INSERT INTO Supplier (SupplierName, SupplierPhone)
VALUES
('ABC Suppliers', '9876543210'),
('XYZ Traders', '9876543211'),
('Global Distributors', '9876543212'),
('Fresh Supplies', '9876543213'),
('Office Mart', '9876543214'),
('Footwear Hub', '9876543215'),
('Home Appliances Ltd', '9876543216'),
('Sports World', '9876543217'),
('Toy Kingdom', '9876543218'),
('Accessory Point', '9876543219');



/*
=========================================================
3. INSERT WAREHOUSE DATA
=========================================================
*/

INSERT INTO Warehouse (WarehouseName)
VALUES
('Chennai'),
('Madurai'),
('Coimbatore'),
('Bangalore'),
('Hyderabad'),
('Mumbai'),
('Delhi'),
('Pune'),
('Kochi'),
('Trichy');



/*
=========================================================
4. INSERT PRODUCT DATA
=========================================================

CategoryID and SupplierID are retrieved using
their respective names.

This avoids hardcoding IDENTITY values.
=========================================================
*/

INSERT INTO Product
(
    SKU,
    ProductName,
    CategoryID,
    SupplierID
)
SELECT
    V.SKU,
    V.ProductName,
    C.CategoryID,
    S.SupplierID
FROM
(
    VALUES
    ('P101', 'Laptop', 'Electronics', 'ABC Suppliers'),
    ('P102', 'Office Chair', 'Furniture', 'XYZ Traders'),
    ('P103', 'T-Shirt', 'Clothing', 'Global Distributors'),
    ('P104', 'Rice Bag', 'Groceries', 'Fresh Supplies'),
    ('P105', 'Notebook', 'Stationery', 'Office Mart'),
    ('P106', 'Running Shoes', 'Footwear', 'Footwear Hub'),
    ('P107', 'Refrigerator', 'Appliances', 'Home Appliances Ltd'),
    ('P108', 'Football', 'Sports', 'Sports World'),
    ('P109', 'Toy Car', 'Toys', 'Toy Kingdom'),
    ('P110', 'Watch', 'Accessories', 'Accessory Point')
) AS V(SKU, ProductName, CategoryName, SupplierName)
INNER JOIN Category C
    ON C.CategoryName = V.CategoryName
INNER JOIN Supplier S
    ON S.SupplierName = V.SupplierName;



/*
=========================================================
5. INSERT STOCK DATA
=========================================================

Each product is assigned to a warehouse.

ProductID and WarehouseID are retrieved
using SKU and WarehouseName.
=========================================================
*/

INSERT INTO Stock
(
    ProductID,
    WarehouseID,
    Quantity,
    ReorderLevel
)
SELECT
    P.ProductID,
    W.WarehouseID,
    V.Quantity,
    V.ReorderLevel
FROM
(
    VALUES
    ('P101', 'Chennai', 50, 10),
    ('P102', 'Madurai', 30, 5),
    ('P103', 'Coimbatore', 100, 20),
    ('P104', 'Bangalore', 200, 50),
    ('P105', 'Hyderabad', 150, 30),
    ('P106', 'Mumbai', 40, 10),
    ('P107', 'Delhi', 25, 5),
    ('P108', 'Pune', 60, 15),
    ('P109', 'Kochi', 80, 20),
    ('P110', 'Trichy', 35, 10)
) AS V(SKU, WarehouseName, Quantity, ReorderLevel)
INNER JOIN Product P
    ON P.SKU = V.SKU
INNER JOIN Warehouse W
    ON W.WarehouseName = V.WarehouseName;



/*
=========================================================
6. INSERT PURCHASE ORDER DATA
=========================================================

NEXT VALUE FOR generates unique purchase-order numbers.

SupplierID is retrieved from Supplier.
OrderDate uses its DEFAULT constraint.
=========================================================
*/

INSERT INTO PurchaseOrder
(
    PurchaseOrderNumber,
    SupplierID
)
SELECT
    NEXT VALUE FOR PurchaseOrderSequence,
    SupplierID
FROM Supplier;



/*
=========================================================
VERIFY SUCCESSFUL INSERTIONS
=========================================================
*/

SELECT * FROM Category;
SELECT * FROM Supplier;
SELECT * FROM Warehouse;
SELECT * FROM Product;
SELECT * FROM Stock;
SELECT * FROM PurchaseOrder;



/*
=========================================================
TASK 4: FOUR DELIBERATELY FAILING INSERTS

Each INSERT is enclosed in TRY/CATCH so that
one failure does not stop the remaining tests.
=========================================================
*/


/*
FAILURE 1: DUPLICATE KEY

P101 already exists in Product.
SKU has a UNIQUE constraint.
*/

BEGIN TRY

    INSERT INTO Product
    (
        SKU,
        ProductName,
        CategoryID,
        SupplierID
    )
    VALUES
    (
        'P101',
        'Gaming Laptop',
        (SELECT CategoryID FROM Category
         WHERE CategoryName = 'Electronics'),
        (SELECT SupplierID FROM Supplier
         WHERE SupplierName = 'ABC Suppliers')
    );

END TRY
BEGIN CATCH

    PRINT 'FAILURE 1: Duplicate SKU.';
    PRINT ERROR_MESSAGE();

END CATCH


/*
FAILURE 2: MISSING PARENT

CategoryID 9999 does not exist.
The Product foreign key prevents insertion.
*/

BEGIN TRY

    INSERT INTO Product
    (
        SKU,
        ProductName,
        CategoryID,
        SupplierID
    )
    VALUES
    (
        'P999',
        'Invalid Product',
        9999,
        (SELECT SupplierID FROM Supplier
         WHERE SupplierName = 'ABC Suppliers')
    );

END TRY
BEGIN CATCH

    PRINT 'FAILURE 2: Referenced parent does not exist.';
    PRINT ERROR_MESSAGE();

END CATCH


/*
FAILURE 3: NEGATIVE QUANTITY

Quantity cannot be negative.
The CHECK constraint prevents insertion.
*/

BEGIN TRY

    INSERT INTO Stock
    (
        ProductID,
        WarehouseID,
        Quantity,
        ReorderLevel
    )
    VALUES
    (
        (SELECT ProductID FROM Product WHERE SKU = 'P101'),
        (SELECT WarehouseID FROM Warehouse
         WHERE WarehouseName = 'Chennai'),
        -10,
        5
    );

END TRY
BEGIN CATCH

    PRINT 'FAILURE 3: Negative quantity.';
    PRINT ERROR_MESSAGE();

END CATCH


/*
FAILURE 4: NULL IN MANDATORY COLUMN

SupplierPhone is NOT NULL.
SQL Server prevents inserting NULL.
*/

BEGIN TRY

    INSERT INTO Supplier
    (
        SupplierName,
        SupplierPhone
    )
    VALUES
    (
        'Invalid Supplier',
        NULL
    );

END TRY
BEGIN CATCH

    PRINT 'FAILURE 4: NULL in mandatory column.';
    PRINT ERROR_MESSAGE();

END CATCH


/*
=========================================================
PROJECT: RETAIL INVENTORY MANAGEMENT
FILE: merge_demo.sql

PURPOSE:
1. Create a supplier-feed table.
2. Insert supplier stock-feed records.
3. Synchronize SupplierFeed with Stock using MERGE.
4. Capture inserted and updated records using OUTPUT.
=========================================================
*/

USE Inventory


/*
=========================================================
STEP 1: CREATE SUPPLIER FEED TABLE

This table temporarily stores stock information
received from the supplier.
=========================================================
*/

CREATE TABLE SupplierFeed
(
    FeedID INT IDENTITY(1,1) NOT NULL,

    SKU VARCHAR(30) NOT NULL,

    WarehouseName VARCHAR(100) NOT NULL,

    Quantity INT NOT NULL,

    ReorderLevel INT NOT NULL,

    CONSTRAINT PK_SupplierFeed
        PRIMARY KEY (FeedID),

    CONSTRAINT CK_SupplierFeed_Quantity
        CHECK (Quantity >= 0),

    CONSTRAINT CK_SupplierFeed_ReorderLevel
        CHECK (ReorderLevel >= 0)
)

/*
=========================================================
STEP 2: INSERT SUPPLIER FEED DATA

Some records already exist in Stock.
Some records are new.
=========================================================
*/

INSERT INTO SupplierFeed
(
    SKU,
    WarehouseName,
    Quantity,
    ReorderLevel
)
VALUES
('P101', 'Chennai', 45, 10),
('P102', 'Madurai', 25, 5),
('P101', 'Madurai', 20, 5),
('P103', 'Chennai', 75, 15);



/*
=========================================================
STEP 3: VIEW SUPPLIER FEED
=========================================================
*/

SELECT * FROM SupplierFeed;


/*
=========================================================
STEP 4: MERGE SUPPLIER FEED INTO STOCK

MATCH CONDITION:
ProductID + WarehouseID

WHEN MATCHED:
Update existing stock records.

WHEN NOT MATCHED:
Insert new stock records.

OUTPUT:
Capture whether a row was INSERTED or UPDATED.
Also capture old and new quantities.
=========================================================
*/

MERGE INTO Stock AS Target

USING
(
    SELECT
        P.ProductID,
        W.WarehouseID,
        SF.Quantity,
        SF.ReorderLevel

    FROM SupplierFeed SF

    INNER JOIN Product P
        ON P.SKU = SF.SKU

    INNER JOIN Warehouse W
        ON W.WarehouseName = SF.WarehouseName

) AS Source

ON
(
    Target.ProductID = Source.ProductID
    AND
    Target.WarehouseID = Source.WarehouseID
)

-- Update existing records
WHEN MATCHED THEN

    UPDATE SET

        Target.Quantity = Source.Quantity,

        Target.ReorderLevel = Source.ReorderLevel

-- Insert records that do not exist
WHEN NOT MATCHED BY TARGET THEN

    INSERT
    (
        ProductID,
        WarehouseID,
        Quantity,
        ReorderLevel
    )

    VALUES
    (
        Source.ProductID,
        Source.WarehouseID,
        Source.Quantity,
        Source.ReorderLevel
    )

-- Capture inserted and updated records
OUTPUT

    $action AS ActionPerformed,

    inserted.ProductID,

    inserted.WarehouseID,

    deleted.Quantity AS OldQuantity,

    inserted.Quantity AS NewQuantity,

    deleted.ReorderLevel AS OldReorderLevel,

    inserted.ReorderLevel AS NewReorderLevel;



/*
=========================================================
STEP 5: VERIFY FINAL STOCK DATA
=========================================================
*/

SELECT

    P.SKU,

    P.ProductName,

    W.WarehouseName,

    S.Quantity,

    S.ReorderLevel

FROM Stock S

INNER JOIN Product P
    ON P.ProductID = S.ProductID

INNER JOIN Warehouse W
    ON W.WarehouseID = S.WarehouseID

ORDER BY P.SKU, W.WarehouseName;