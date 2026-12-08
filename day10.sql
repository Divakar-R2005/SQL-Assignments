
USE RetailSalesDB

-- ============================
-- Task 1
-- ============================
-- Table to store product prices
CREATE TABLE dbo.ProductPrice
(
    ProductPriceID INT IDENTITY(1,1) NOT NULL,
    ProductID INT NOT NULL,
    Price DECIMAL(10,2) NOT NULL,

    CONSTRAINT PK_ProductPrice
        PRIMARY KEY (ProductPriceID),

    CONSTRAINT FK_ProductPrice_Products
        FOREIGN KEY (ProductID)
        REFERENCES dbo.Products(ProductID),

    CONSTRAINT UQ_ProductPrice_ProductID
        UNIQUE (ProductID),

    CONSTRAINT CK_ProductPrice_Price
        CHECK (Price >= 0)
)

-- Audit table to store price changes
CREATE TABLE dbo.PriceAudit
(
    AuditID INT IDENTITY(1,1) NOT NULL,
    ProductID INT NOT NULL,
    OldPrice DECIMAL(10,2) NOT NULL,
    NewPrice DECIMAL(10,2) NOT NULL,
    ChangedBy NVARCHAR(128) NOT NULL,
    ChangedAt DATETIME2 NOT NULL,

    CONSTRAINT PK_PriceAudit
        PRIMARY KEY (AuditID)
)

-- Populate ProductPrice using existing product data
INSERT INTO dbo.ProductPrice (ProductID, Price)
SELECT ProductID, UnitPrice
FROM dbo.Products


CREATE OR ALTER TRIGGER dbo.trg_ProductPrice_AfterUpdate
ON dbo.ProductPrice
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON

    INSERT INTO dbo.PriceAudit
    (
        ProductID,
        OldPrice,
        NewPrice,
        ChangedBy,
        ChangedAt
    )
    SELECT
        d.ProductID,
        d.Price,
        i.Price,
        SUSER_SNAME(),
        SYSDATETIME()
    FROM deleted d
    INNER JOIN inserted i
        ON d.ProductID = i.ProductID
    WHERE d.Price <> i.Price
END

-- =======================
-- Task 2
-- =======================
CREATE TABLE dbo.PriceRejectionAudit
(
    RejectionID INT IDENTITY(1,1) PRIMARY KEY,
    ProductID INT NOT NULL,
    CurrentPrice DECIMAL(10,2) NOT NULL,
    AttemptedPrice DECIMAL(10,2) NOT NULL,
    CostPrice DECIMAL(10,2) NOT NULL,
    RejectedBy NVARCHAR(128) NOT NULL,
    RejectedAt DATETIME2 NOT NULL
)


CREATE OR ALTER TRIGGER dbo.trg_ProductPrice_InsteadOfUpdate
ON dbo.ProductPrice
INSTEAD OF UPDATE
AS
BEGIN
    SET NOCOUNT ON

    -- Log rejected price changes
    INSERT INTO dbo.PriceRejectionAudit
    (
        ProductID,
        CurrentPrice,
        AttemptedPrice,
        CostPrice,
        RejectedBy,
        RejectedAt
    )
    SELECT
        i.ProductID,
        d.Price,
        i.Price,
        p.CostPrice,
        SUSER_SNAME(),
        SYSDATETIME()
    FROM inserted i
    INNER JOIN deleted d
        ON i.ProductPriceID = d.ProductPriceID
    INNER JOIN dbo.Products p
        ON i.ProductID = p.ProductID
    WHERE i.Price < p.CostPrice

    -- Apply only valid price changes
    UPDATE pp
    SET
        pp.ProductID = i.ProductID,
        pp.Price = i.Price
    FROM dbo.ProductPrice pp
    INNER JOIN inserted i
        ON pp.ProductPriceID = i.ProductPriceID
    INNER JOIN dbo.Products p
        ON i.ProductID = p.ProductID
    WHERE i.Price >= p.CostPrice
END

-- ======================
-- Task 3
-- ======================
-- Find a product with a positive cost price
DECLARE @ProductID INT
DECLARE @CostPrice DECIMAL(10,2)

SELECT TOP 1
    @ProductID = pp.ProductID,
    @CostPrice = p.CostPrice
FROM dbo.ProductPrice pp
INNER JOIN dbo.Products p
    ON pp.ProductID = p.ProductID
WHERE p.CostPrice > 0
ORDER BY pp.ProductID

-- Update price above cost
UPDATE dbo.ProductPrice
SET Price = @CostPrice + 10
WHERE ProductID = @ProductID

-- Verify current price
SELECT *
FROM dbo.ProductPrice
WHERE ProductID = @ProductID

-- Verify audit history
SELECT *
FROM dbo.PriceAudit
WHERE ProductID = @ProductID


-- Attempt to set price below cost
UPDATE dbo.ProductPrice
SET Price = @CostPrice / 2
WHERE ProductID = @ProductID

-- Verify that the price did not change
SELECT *
FROM dbo.ProductPrice
WHERE ProductID = @ProductID

-- Verify rejected attempt
SELECT *
FROM dbo.PriceRejectionAudit
WHERE ProductID = @ProductID



UPDATE pp
SET pp.Price = p.CostPrice + 20
FROM dbo.ProductPrice pp
INNER JOIN dbo.Products p
    ON pp.ProductID = p.ProductID
WHERE p.CostPrice > 0
AND pp.ProductID IN
(
    SELECT TOP 3 ProductID
    FROM dbo.Products
    WHERE CostPrice > 0
    ORDER BY ProductID
)

-- Check audit records
SELECT *
FROM dbo.PriceAudit
ORDER BY AuditID DESC



UPDATE pp
SET pp.Price = p.CostPrice / 2
FROM dbo.ProductPrice pp
INNER JOIN dbo.Products p
    ON pp.ProductID = p.ProductID
WHERE p.CostPrice > 0
AND pp.ProductID IN
(
    SELECT TOP 3 ProductID
    FROM dbo.Products
    WHERE CostPrice > 0
    ORDER BY ProductID
)

-- Check rejected attempts
SELECT *
FROM dbo.PriceRejectionAudit
ORDER BY RejectionID DESC

-- Verify current prices
SELECT
    pp.ProductID,
    pp.Price,
    p.CostPrice
FROM dbo.ProductPrice pp
INNER JOIN dbo.Products p
    ON pp.ProductID = p.ProductID
ORDER BY pp.ProductID



DECLARE @ProductID INT
DECLARE @CostPrice DECIMAL(10,2)

SELECT TOP 1
    @ProductID = pp.ProductID,
    @CostPrice = p.CostPrice
FROM dbo.ProductPrice pp
INNER JOIN dbo.Products p
    ON pp.ProductID = p.ProductID
WHERE p.CostPrice > 0
ORDER BY pp.ProductID

UPDATE dbo.ProductPrice
SET Price = @CostPrice / 2
WHERE ProductID = @ProductID

SELECT *
FROM dbo.PriceRejectionAudit
WHERE ProductID = @ProductID
ORDER BY RejectionID DESC


-- =====================
-- Task 5
-- =====================


CREATE OR ALTER PROCEDURE dbo.usp_ProductPriceReport
    @SortColumn SYSNAME,
    @SortDirection VARCHAR(4),
    @MinPrice DECIMAL(10,2) = 0
AS
BEGIN
    SET NOCOUNT ON

    -- Validate sort column
    IF @SortColumn NOT IN
    (
        'ProductID',
        'ProductName',
        'Price',
        'CostPrice'
    )
    BEGIN
        THROW 50001, 'Invalid sort column.', 1
    END

    -- Validate sort direction
    SET @SortDirection = UPPER(@SortDirection)

    IF @SortDirection NOT IN ('ASC', 'DESC')
    BEGIN
        THROW 50002, 'Invalid sort direction.', 1
    END

    DECLARE @OrderBy NVARCHAR(200)

    -- Select the correct table alias for the sort column
    SET @OrderBy =
        CASE
            WHEN @SortColumn IN ('ProductID', 'Price')
                THEN 'pp.' + QUOTENAME(@SortColumn)
            ELSE 'p.' + QUOTENAME(@SortColumn)
        END

    DECLARE @SQL NVARCHAR(MAX)

    SET @SQL =
        N'SELECT
              pp.ProductID,
              p.ProductName,
              pp.Price,
              p.CostPrice
          FROM dbo.ProductPrice pp
          INNER JOIN dbo.Products p
              ON pp.ProductID = p.ProductID
          WHERE pp.Price >= @MinPrice
          ORDER BY ' + @OrderBy + N' ' + @SortDirection

    -- Execute dynamic SQL with a parameter
    EXEC sp_executesql
        @SQL,
        N'@MinPrice DECIMAL(10,2)',
        @MinPrice = @MinPrice
END

-- sort by price in asc order
EXEC dbo.usp_ProductPriceReport
    @SortColumn = 'Price',
    @SortDirection = 'ASC',
    @MinPrice = 0
-- sort by product name in desc order
EXEC dbo.usp_ProductPriceReport
    @SortColumn = 'ProductName',
    @SortDirection = 'DESC',
    @MinPrice = 100
-- sort by cost price
EXEC dbo.usp_ProductPriceReport
    @SortColumn = 'CostPrice',
    @SortDirection = 'ASC',
    @MinPrice = 0

-- SQL injection prevention

EXEC dbo.usp_ProductPriceReport -- outputs error 50001, invalid sort column
    @SortColumn = 'Price; DROP TABLE dbo.Products;--',
    @SortDirection = 'ASC',
    @MinPrice = 0

SELECT * FROM dbo.Products
EXEC dbo.usp_ProductPriceReport --outputs error 50002, invalid sort column
    @SortColumn = 'Price',
    @SortDirection = 'ASC; DROP TABLE dbo.Products',
    @MinPrice = 0