
-- Create Database
CREATE DATABASE RetailSalesDB

USE RetailSalesDB;


-- 1. Customers Table
CREATE TABLE Customers
(
    CustomerID INT IDENTITY(1,1) NOT NULL,
    FirstName VARCHAR(50) NOT NULL,
    LastName VARCHAR(50) NOT NULL,
    Email VARCHAR(150),
    Phone VARCHAR(20),

    CONSTRAINT PK_Customers
        PRIMARY KEY (CustomerID),

    CONSTRAINT UQ_Customers_Email
        UNIQUE (Email)
);


-- 2. Categories Table
CREATE TABLE Categories
(
    CategoryID INT IDENTITY(1,1) NOT NULL,
    CategoryName VARCHAR(100) NOT NULL,

    CONSTRAINT PK_Categories
        PRIMARY KEY (CategoryID),

    CONSTRAINT UQ_Categories_CategoryName
        UNIQUE (CategoryName)
);


-- 3. Products Table
CREATE TABLE Products
(
    ProductID INT IDENTITY(1,1) NOT NULL,
    CategoryID INT NOT NULL,
    ProductName VARCHAR(100) NOT NULL,
    UnitPrice DECIMAL(10,2) NOT NULL,

    CONSTRAINT PK_Products
        PRIMARY KEY (ProductID),

    CONSTRAINT FK_Products_Categories
        FOREIGN KEY (CategoryID)
        REFERENCES Categories(CategoryID),

    CONSTRAINT CK_Products_UnitPrice
        CHECK (UnitPrice >= 0)
);


-- 4. Orders Table
CREATE TABLE Orders
(
    OrderID INT IDENTITY(1,1) NOT NULL,
    CustomerID INT NOT NULL,
    OrderDate DATETIME2 NOT NULL
        CONSTRAINT DF_Orders_OrderDate DEFAULT SYSDATETIME(),

    OrderStatus VARCHAR(30) NOT NULL
        CONSTRAINT DF_Orders_OrderStatus DEFAULT 'Pending',

    CONSTRAINT PK_Orders
        PRIMARY KEY (OrderID),

    CONSTRAINT FK_Orders_Customers
        FOREIGN KEY (CustomerID)
        REFERENCES Customers(CustomerID),

    CONSTRAINT CK_Orders_OrderStatus
        CHECK (OrderStatus IN ('Pending', 'Processing', 'Shipped', 'Delivered', 'Cancelled'))
);


-- 5. Order_Items Table
CREATE TABLE Order_Items
(
    OrderItemID INT IDENTITY(1,1) NOT NULL,
    OrderID INT NOT NULL,
    ProductID INT NOT NULL,
    Quantity INT NOT NULL,
    UnitPrice DECIMAL(10,2) NOT NULL,

    CONSTRAINT PK_Order_Items
        PRIMARY KEY (OrderItemID),

    CONSTRAINT FK_Order_Items_Orders
        FOREIGN KEY (OrderID)
        REFERENCES Orders(OrderID),

    CONSTRAINT FK_Order_Items_Products
        FOREIGN KEY (ProductID)
        REFERENCES Products(ProductID),

    CONSTRAINT CK_Order_Items_Quantity
        CHECK (Quantity > 0),

    CONSTRAINT CK_Order_Items_UnitPrice
        CHECK (UnitPrice >= 0),

    CONSTRAINT UQ_Order_Items_Order_Product
        UNIQUE (OrderID, ProductID)
);


-- 6. Payments Table
CREATE TABLE Payments
(
    PaymentID INT IDENTITY(1,1) NOT NULL,
    OrderID INT NOT NULL,
    PaymentDate DATETIME2
        CONSTRAINT DF_Payments_PaymentDate DEFAULT SYSDATETIME(),
    Amount DECIMAL(10,2) NOT NULL,
    PaymentMethod VARCHAR(30) NOT NULL,
    PaymentStatus VARCHAR(30) NOT NULL
        CONSTRAINT DF_Payments_PaymentStatus DEFAULT 'Pending',

    CONSTRAINT PK_Payments
        PRIMARY KEY (PaymentID),

    CONSTRAINT FK_Payments_Orders
        FOREIGN KEY (OrderID)
        REFERENCES Orders(OrderID),

    CONSTRAINT CK_Payments_Amount
        CHECK (Amount > 0),

    CONSTRAINT CK_Payments_PaymentMethod
        CHECK (PaymentMethod IN ('Cash', 'Card', 'UPI', 'Net Banking')),

    CONSTRAINT CK_Payments_PaymentStatus
        CHECK (PaymentStatus IN ('Pending', 'Completed', 'Failed', 'Refunded'))
);

ALTER TABLE Customers
ADD City VARCHAR(80) NULL;

INSERT INTO Customers (FirstName, LastName, Email, Phone, City)
VALUES
('Arun', 'Kumar', 'arun@gmail.com', '9876543210', 'Chennai'),
('Priya', 'Sharma', 'priya.yahoo.com', '98765ABC10', 'Mumbai'),
('Rahul', 'Verma', 'rahul@gmail.com', '9123456780', 'Delhi'),
('Sneha', 'Reddy', 'sneha@gmail', '987654321', 'Chennai'),
('Karthik', 'Rajan', 'karthik@gmail.com', '9988776655', 'Bangalore'),
('Divya', 'Menon', 'divya@gmail.com', '9876543211', 'Mumbai'),
('Vikram', 'Singh', 'vikram#gmail.com', '12345', 'Delhi'),
('Ananya', 'Das', 'ananya@gmail.com', '9876501234', 'Hyderabad');

INSERT INTO Categories (CategoryName)
VALUES
('Electronics'),
('Clothing'),
('Home Appliances'),
('Books');

INSERT INTO Products (CategoryID, ProductName, UnitPrice)
VALUES
(1, 'Laptop', 55000.00),
(1, 'Smartphone', 25000.00),
(1, 'Headphones', 2500.00),
(2, 'T-Shirt', 800.00),
(2, 'Jeans', 1800.00),
(3, 'Mixer Grinder', 3500.00),
(3, 'Microwave Oven', 12000.00),
(4, 'SQL Programming', 750.00),
(4, 'Data Structures', 950.00),
(1, 'Keyboard', 1500.00);

INSERT INTO Orders (CustomerID, OrderDate, OrderStatus)
VALUES
(1, '2025-01-05', 'Delivered'),
(1, '2025-01-15', 'Delivered'),
(1, '2025-02-10', 'Delivered'),
(1, '2025-03-05', 'Shipped'),
(2, '2025-02-12', 'Delivered'),
(2, '2025-03-15', 'Delivered'),
(2, '2025-03-20', 'Processing'),
(3, '2025-04-02', 'Delivered'),
(4, '2025-04-02', 'Shipped'),
(5, '2025-05-10', 'Delivered'),
(6, '2025-05-12', 'Delivered'),
(6, '2025-06-01', 'Pending');

INSERT INTO Order_Items (OrderID, ProductID, Quantity, UnitPrice)
VALUES
-- Order 1
(1, 1, 1, 55000.00),
(1, 3, 2, 2500.00),

-- Order 2
(2, 4, 3, 800.00),
(2, 5, 1, 1800.00),

-- Order 3
(3, 2, 1, 25000.00),
(3, 10, 2, 1500.00),

-- Order 4
(4, 8, 2, 750.00),
(4, 9, 1, 950.00),

-- Order 5
(5, 1, 1, 55000.00),
(5, 10, 1, 1500.00),

-- Order 6
(6, 6, 2, 3500.00),
(6, 4, 2, 800.00),

-- Order 7
(7, 7, 1, 12000.00),
(7, 3, 1, 2500.00),

-- Order 8
(8, 2, 2, 25000.00),

-- Order 9
(9, 5, 2, 1800.00),
(9, 8, 1, 750.00),

-- Order 10
(10, 1, 1, 55000.00),
(10, 6, 1, 3500.00),

-- Order 11
(11, 4, 5, 800.00),
(11, 9, 2, 950.00),

-- Order 12
(12, 3, 1, 2500.00),
(12, 10, 1, 1500.00);

INSERT INTO Payments
(OrderID, PaymentDate, Amount, PaymentMethod, PaymentStatus)
VALUES
(1, '2025-01-05', 60000.00, 'UPI', 'Completed'),
(2, '2025-01-15', 4200.00, 'Card', 'Completed'),
(3, '2025-02-10', 28000.00, 'UPI', 'Completed'),
(5, '2025-02-12', 56500.00, 'Card', 'Completed'),
(6, '2025-03-15', 8600.00, 'Cash', 'Completed'),
(7, '2025-03-20', 14500.00, 'UPI', 'Pending'),
(8, '2025-04-02', 50000.00, 'Card', 'Completed'),
(10, '2025-05-10', 58500.00, 'Net Banking', 'Completed'),
(11, '2025-05-12', 5900.00, 'UPI', 'Completed');

SELECT * FROM Customers;
SELECT * FROM Categories;
SELECT * FROM Products;
SELECT * FROM Orders;
SELECT * FROM Order_Items;
SELECT * FROM Payments;

-- Top 5 Products by Revenue
USE RetailSalesDB;

SELECT TOP 5
    p.ProductID,
    p.ProductName,
    SUM(oi.Quantity * oi.UnitPrice) AS TotalRevenue
FROM Products p
INNER JOIN Order_Items oi
    ON p.ProductID = oi.ProductID
GROUP BY
    p.ProductID,
    p.ProductName
ORDER BY
    TotalRevenue DESC;

--Month-wise Sales
SELECT
    FORMAT(o.OrderDate, 'yyyy-MM') AS SalesMonth,
    ROUND(
        SUM(oi.Quantity * oi.UnitPrice), 2
    ) AS MonthlyRevenue
FROM Orders o
INNER JOIN Order_Items oi
    ON o.OrderID = oi.OrderID
GROUP BY
    FORMAT(o.OrderDate, 'yyyy-MM')
ORDER BY
    SalesMonth;

--Customers with More Than 3 Orders
SELECT
    c.CustomerID,
    c.FirstName,
    c.LastName,
    COUNT(o.OrderID) AS TotalOrders
FROM Customers c
INNER JOIN Orders o
    ON c.CustomerID = o.CustomerID
GROUP BY
    c.CustomerID,
    c.FirstName,
    c.LastName
HAVING COUNT(o.OrderID) > 3
ORDER BY TotalOrders DESC;

--Orders Without Payments
SELECT
    o.OrderID,
    o.CustomerID,
    o.OrderDate,
    o.OrderStatus
FROM Orders o
LEFT JOIN Payments p
    ON o.OrderID = p.OrderID
WHERE p.PaymentID IS NULL;

--Average Basket Value Per City
WITH OrderTotals AS
(
    SELECT
        o.OrderID,
        o.CustomerID,
        SUM(oi.Quantity * oi.UnitPrice) AS OrderValue
    FROM Orders o
    INNER JOIN Order_Items oi
        ON o.OrderID = oi.OrderID
    GROUP BY
        o.OrderID,
        o.CustomerID
)
SELECT
    c.City,
    ROUND(AVG(ot.OrderValue), 2) AS AverageBasketValue
FROM Customers c
INNER JOIN OrderTotals ot
    ON c.CustomerID = ot.CustomerID
GROUP BY c.City
ORDER BY AverageBasketValue DESC;

--Customers With No Orders
SELECT
    c.CustomerID,
    CONCAT(c.FirstName, ' ', c.LastName) AS CustomerName,
    c.Email,
    c.City
FROM Customers c
LEFT JOIN Orders o
    ON c.CustomerID = o.CustomerID
WHERE o.OrderID IS NULL;

--Category Revenue Share
SELECT
    c.CategoryName,
    SUM(oi.Quantity * oi.UnitPrice) AS CategoryRevenue,
    ROUND(
        SUM(oi.Quantity * oi.UnitPrice) * 100.0 /
        (SELECT SUM(Quantity * UnitPrice)
         FROM Order_Items),
        2
    ) AS RevenueSharePercentage
FROM Categories c
INNER JOIN Products p
    ON c.CategoryID = p.CategoryID
INNER JOIN Order_Items oi
    ON p.ProductID = oi.ProductID
GROUP BY c.CategoryID, c.CategoryName
ORDER BY RevenueSharePercentage DESC;

--Day With the Highest Sales
SELECT TOP 1
    CAST(o.OrderDate AS DATE) AS SalesDate,
    SUM(oi.Quantity * oi.UnitPrice) AS DailyRevenue
FROM Orders o
INNER JOIN Order_Items oi
    ON o.OrderID = oi.OrderID
GROUP BY CAST(o.OrderDate AS DATE)
ORDER BY DailyRevenue DESC;

--Customer-friendly order report
SELECT
    o.OrderID,
    UPPER(CONCAT(c.FirstName, ' ', c.LastName)) AS CustomerName,
    c.City,
    FORMAT(o.OrderDate, 'dd-MMM-yyyy') AS OrderDate,
    ROUND(SUM(oi.Quantity * oi.UnitPrice), 2) AS OrderTotal,
    DATEDIFF(DAY, o.OrderDate, p.PaymentDate) AS DaysToPayment
FROM Orders o
INNER JOIN Customers c
    ON o.CustomerID = c.CustomerID
INNER JOIN Order_Items oi
    ON o.OrderID = oi.OrderID
LEFT JOIN Payments p
    ON o.OrderID = p.OrderID
GROUP BY
    o.OrderID,
    c.FirstName,
    c.LastName,
    c.City,
    o.OrderDate,
    p.PaymentDate
ORDER BY o.OrderID;

--Find invalid email addresses
SELECT
    CustomerID,
    FirstName,
    LastName,
    Email
FROM Customers
WHERE NOT REGEXP_LIKE(
    Email,
    '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$'
)
OR Email IS NULL;

--Find invalid phone numbers
SELECT
    CustomerID,
    FirstName,
    Phone
FROM Customers
WHERE NOT REGEXP_LIKE(
    Phone,
    '^[6-9][0-9]{9}$'
) 
OR Phone IS NULL;

--Clean invalid email and phone formats
SELECT
    CustomerID,
    FirstName,
    Phone AS OriginalPhone,
    REGEXP_REPLACE(Phone, '[^0-9]', '') AS CleanedPhone
FROM Customers;

--NULL behaviour
SELECT
    COUNT(*) AS TotalRows,
    COUNT(Amount) AS NonNullAmounts,
    AVG(Amount) AS AverageAmount
FROM
(
    SELECT Amount
    FROM (VALUES
        (100.00),
        (NULL),
        (300.00)
    ) AS SampleData(Amount)
) AS Result;