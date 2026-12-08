
USE RetailSalesDB;

INSERT INTO Suppliers (SupplierName)
VALUES
('ABC Distributors'),
('Global Traders'),
('Prime Suppliers');

UPDATE Products
SET
    StockQuantity = 100,
    ReorderLevel = 10,
    CostPrice = UnitPrice * 0.70,
    SupplierID = 1
WHERE SupplierID IS NULL;

SELECT * FROM Suppliers;
SELECT * FROM Products;

-- =================
-- task view
-- =================

CREATE OR ALTER VIEW dbo.vw_OrderSummary
AS
SELECT
    o.OrderID,
    o.OrderDate,
    o.OrderStatus,

    c.CustomerID,
    CONCAT(c.FirstName, ' ', c.LastName) AS CustomerName,

    oi.OrderItemID,

    p.ProductID,
    p.ProductName,

    cat.CategoryName,

    oi.Quantity,
    oi.UnitPrice,

    (oi.Quantity * oi.UnitPrice) AS LineTotal

FROM dbo.Orders o

INNER JOIN dbo.Customers c
    ON o.CustomerID = c.CustomerID

INNER JOIN dbo.Order_Items oi
    ON o.OrderID = oi.OrderID

INNER JOIN dbo.Products p
    ON oi.ProductID = p.ProductID

INNER JOIN dbo.Categories cat
    ON p.CategoryID = cat.CategoryID;

SELECT * FROM dbo.vw_OrderSummary;

CREATE OR ALTER VIEW dbo.vw_LowStock
AS
SELECT
    ProductID,
    ProductName,
    StockQuantity,
    ReorderLevel

FROM dbo.Products

WHERE StockQuantity <= ReorderLevel

WITH CHECK OPTION;

SELECT * FROM dbo.vw_LowStock;

UPDATE dbo.vw_LowStock
SET ReorderLevel = ReorderLevel + 5
WHERE ProductID = 1;

-- error because of check option
UPDATE dbo.vw_LowStock
SET StockQuantity = 20
WHERE ProductID = 1;

-- ===================
-- Task 2 schemabinding
-- ===================

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET ARITHABORT ON;
SET NUMERIC_ROUNDABORT OFF;

IF EXISTS
(
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IX_DailySalesTotals'
      AND object_id = OBJECT_ID('dbo.vw_DailySalesTotals')
)
BEGIN
    DROP INDEX IX_DailySalesTotals
    ON dbo.vw_DailySalesTotals;
END;

CREATE OR ALTER VIEW dbo.vw_DailySalesTotals
WITH SCHEMABINDING
AS
SELECT
    o.SalesDate,

    COUNT_BIG(*) AS TotalOrderLines,

    SUM(oi.Quantity * oi.UnitPrice) AS TotalSales

FROM dbo.Orders o

INNER JOIN dbo.Order_Items oi
    ON o.OrderID = oi.OrderID

GROUP BY
    o.SalesDate;

CREATE UNIQUE CLUSTERED INDEX IX_DailySalesTotals
ON dbo.vw_DailySalesTotals(SalesDate);

SELECT *
FROM dbo.vw_DailySalesTotals
ORDER BY SalesDate;

-- ==============
-- sp placeorder
-- ==============

CREATE OR ALTER PROCEDURE dbo.usp_PlaceOrder

    @CustomerID INT,

    @OrderItemsJson NVARCHAR(MAX),

    @OrderID INT OUTPUT

AS
BEGIN

    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @OrderID = NULL;

    BEGIN TRY

        -- Validate JSON input
        IF @OrderItemsJson IS NULL
           OR ISJSON(@OrderItemsJson) <> 1
        BEGIN
            THROW 50001, 'Invalid order items JSON.', 1;
        END;

        -- Temporary storage for incoming order items
        DECLARE @RawLines TABLE
        (
            ProductID INT NULL,
            Quantity INT NULL
        );

        INSERT INTO @RawLines
        (
            ProductID,
            Quantity
        )
        SELECT
            ProductID,
            Quantity
        FROM OPENJSON(@OrderItemsJson)
        WITH
        (
            ProductID INT '$.ProductID',
            Quantity INT '$.Quantity'
        );

        -- Validate order items
        IF NOT EXISTS (SELECT 1 FROM @RawLines)
        BEGIN
            THROW 50002, 'Order must contain at least one product.', 1;
        END;

        IF EXISTS
        (
            SELECT 1
            FROM @RawLines
            WHERE ProductID IS NULL
               OR Quantity IS NULL
               OR Quantity <= 0
        )
        BEGIN
            THROW 50003, 'Invalid product ID or quantity.', 1;
        END;

        -- Combine duplicate product entries
        DECLARE @Lines TABLE
        (
            ProductID INT PRIMARY KEY,
            Quantity BIGINT NOT NULL
        );

        INSERT INTO @Lines
        (
            ProductID,
            Quantity
        )
        SELECT
            ProductID,
            SUM(CONVERT(BIGINT, Quantity))
        FROM @RawLines
        GROUP BY ProductID;

        IF EXISTS
        (
            SELECT 1
            FROM @Lines
            WHERE Quantity > 2147483647
        )
        BEGIN
            THROW 50004, 'Requested quantity is too large.', 1;
        END;

        BEGIN TRANSACTION;

        -- Validate customer
        IF NOT EXISTS
        (
            SELECT 1
            FROM dbo.Customers
            WHERE CustomerID = @CustomerID
        )
        BEGIN
            THROW 50005, 'Customer does not exist.', 1;
        END;

        -- Validate product existence and available stock
        IF EXISTS
        (
            SELECT 1
            FROM @Lines l

            LEFT JOIN dbo.Products p
                WITH (UPDLOCK, HOLDLOCK)

                ON l.ProductID = p.ProductID

            WHERE p.ProductID IS NULL
               OR p.StockQuantity < l.Quantity
        )
        BEGIN
            THROW 50006, 'Insufficient stock or invalid product.', 1;
        END;

        -- Insert order
        INSERT INTO dbo.Orders
        (
            CustomerID,
            OrderStatus
        )
        VALUES
        (
            @CustomerID,
            'Pending'
        );

        SET @OrderID = CONVERT(INT, SCOPE_IDENTITY());

        -- Insert order lines
        INSERT INTO dbo.Order_Items
        (
            OrderID,
            ProductID,
            Quantity,
            UnitPrice
        )
        SELECT
            @OrderID,
            l.ProductID,
            CONVERT(INT, l.Quantity),
            p.UnitPrice

        FROM @Lines l

        INNER JOIN dbo.Products p
            ON l.ProductID = p.ProductID;

        -- Reduce available stock
        UPDATE p
        SET
            p.StockQuantity =
                p.StockQuantity - CONVERT(INT, l.Quantity)

        FROM dbo.Products p

        INNER JOIN @Lines l
            ON p.ProductID = l.ProductID;

        COMMIT TRANSACTION;

        PRINT 'Order placed successfully.';

        SELECT @OrderID AS GeneratedOrderID;

    END TRY

    BEGIN CATCH

        IF @@TRANCOUNT > 0
        BEGIN
            ROLLBACK TRANSACTION;
        END;

        SET @OrderID = NULL;

        THROW;

    END CATCH;

END;


SELECT * FROM Customers;

SELECT
    ProductID,
    ProductName,
    UnitPrice,
    StockQuantity
FROM Products;

DECLARE @NewOrderID INT;

EXEC dbo.usp_PlaceOrder

    @CustomerID = 1,

    @OrderItemsJson =
    N'[
        {"ProductID": 4, "Quantity": 2},
        {"ProductID": 5, "Quantity": 3},
        {"ProductID": 6, "Quantity": 1}
    ]',

    @OrderID = @NewOrderID OUTPUT;

SELECT @NewOrderID AS NewOrderNumber;

SELECT *
FROM Orders
WHERE OrderID = @NewOrderID;

SELECT
    ProductID,
    ProductName,
    StockQuantity
FROM Products;

DECLARE @FailedOrderID INT;

EXEC dbo.usp_PlaceOrder

    @CustomerID = 1,

    @OrderItemsJson =
    N'[
        {"ProductID": 1, "Quantity": 999999}
    ]',

    @OrderID = @FailedOrderID OUTPUT;

-- ==============================
-- task 4 user defined functions
-- ==============================

CREATE OR ALTER FUNCTION dbo.fn_OrderTotalWithTax
(
    @OrderID INT
)
RETURNS DECIMAL(18,2)
AS
BEGIN

    DECLARE @Total DECIMAL(18,2);

    SELECT
        @Total =
            COALESCE(SUM(Quantity * UnitPrice), 0) * 1.18

    FROM dbo.Order_Items

    WHERE OrderID = @OrderID;

    RETURN @Total;

END;

SELECT
    OrderID,

    dbo.fn_OrderTotalWithTax(OrderID)
        AS TotalWithTax

FROM dbo.Orders;

SELECT dbo.fn_OrderTotalWithTax(1)
AS OrderTotalWithTax;

CREATE OR ALTER FUNCTION dbo.fn_CustomerOrders
(
    @CustomerID INT
)
RETURNS TABLE
AS
RETURN
(
    SELECT

        o.OrderID,

        o.OrderDate,

        o.OrderStatus,

        CAST
        (
            COALESCE(SUM(oi.Quantity * oi.UnitPrice), 0)
            AS DECIMAL(18,2)
        ) AS Subtotal,

        CAST
        (
            COALESCE(SUM(oi.Quantity * oi.UnitPrice), 0) * 0.18
            AS DECIMAL(18,2)
        ) AS Tax,

        CAST
        (
            COALESCE(SUM(oi.Quantity * oi.UnitPrice), 0) * 1.18
            AS DECIMAL(18,2)
        ) AS TotalWithTax

    FROM dbo.Orders o

    LEFT JOIN dbo.Order_Items oi
        ON o.OrderID = oi.OrderID

    WHERE o.CustomerID = @CustomerID

    GROUP BY
        o.OrderID,
        o.OrderDate,
        o.OrderStatus
);

SELECT *
FROM dbo.fn_CustomerOrders(1);

-- Views
SELECT * FROM dbo.vw_OrderSummary;

SELECT * FROM dbo.vw_LowStock;

-- Indexed view
SELECT * FROM dbo.vw_DailySalesTotals;

-- Scalar function
SELECT dbo.fn_OrderTotalWithTax(1)
AS OrderTotal;

-- Inline table-valued function
SELECT *
FROM dbo.fn_CustomerOrders(1);

-- Stored procedure
SELECT *
FROM sys.procedures
WHERE name = 'usp_PlaceOrder';

-- All created views
SELECT
    name,
    type_desc
FROM sys.objects
WHERE type = 'V'
AND name IN
(
    'vw_OrderSummary',
    'vw_LowStock',
    'vw_DailySalesTotals'
);

-- All created functions
SELECT
    name,
    type_desc
FROM sys.objects
WHERE type IN ('FN', 'IF')
AND name IN
(
    'fn_OrderTotalWithTax',
    'fn_CustomerOrders'
);


-- =========================
-- cursor
-- =========================

USE RetailSalesDB;

CREATE TABLE OrderFollowUps
(
    FollowUpID INT IDENTITY(1,1) PRIMARY KEY,

    OrderID INT NOT NULL,

    FollowUpDate DATETIME2 NOT NULL
        DEFAULT SYSDATETIME(),

    FollowUpNote VARCHAR(255),

    CONSTRAINT FK_OrderFollowUps_Orders
        FOREIGN KEY (OrderID)
        REFERENCES Orders(OrderID)
);

SELECT
    OrderID,
    OrderDate,
    OrderStatus
FROM Orders;

UPDATE Orders
SET
    OrderDate = DATEADD(DAY, -5, GETDATE()),
    OrderStatus = 'Pending'
WHERE OrderID IN (1, 2);

UPDATE Orders
SET
    OrderDate = DATEADD(DAY, -1, GETDATE()),
    OrderStatus = 'Pending'
WHERE OrderID = 3;

DECLARE @OrderID INT;

-- Declare cursor
DECLARE OrderFollowUpCursor CURSOR FAST_FORWARD
FOR
    SELECT OrderID
    FROM Orders
    WHERE OrderStatus = 'Pending'
      AND OrderDate < DATEADD(DAY, -3, GETDATE());

-- Open cursor
OPEN OrderFollowUpCursor;

-- Fetch first order
FETCH NEXT FROM OrderFollowUpCursor
INTO @OrderID;

-- Process orders one by one
WHILE @@FETCH_STATUS = 0
BEGIN

    -- Avoid duplicate follow-up records
    IF NOT EXISTS
    (
        SELECT 1
        FROM OrderFollowUps
        WHERE OrderID = @OrderID
    )
    BEGIN

        INSERT INTO OrderFollowUps
        (
            OrderID,
            FollowUpNote
        )
        VALUES
        (
            @OrderID,
            'Order pending for more than three days. Follow-up required.'
        );

    END;

    -- Fetch next order
    FETCH NEXT FROM OrderFollowUpCursor
    INTO @OrderID;

END;

-- Close cursor
CLOSE OrderFollowUpCursor;

-- Release cursor resources
DEALLOCATE OrderFollowUpCursor;

SELECT
    f.FollowUpID,
    f.OrderID,
    o.OrderDate,
    o.OrderStatus,
    f.FollowUpDate,
    f.FollowUpNote

FROM OrderFollowUps f

INNER JOIN Orders o
    ON f.OrderID = o.OrderID

ORDER BY f.FollowUpID;

INSERT INTO OrderFollowUps
(
    OrderID,
    FollowUpNote
)
SELECT
    o.OrderID,
    'Order pending for more than three days. Follow-up required.'

FROM Orders o

WHERE o.OrderStatus = 'Pending'

AND o.OrderDate < DATEADD(DAY, -3, GETDATE())

AND NOT EXISTS
(
    SELECT 1
    FROM OrderFollowUps f
    WHERE f.OrderID = o.OrderID
);

SELECT *
FROM OrderFollowUps;

DELETE FROM OrderFollowUps;

