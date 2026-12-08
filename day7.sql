
CREATE DATABASE LogisticsShipmentAnalysis

USE LogisticsShipmentAnalysis

-- =============================================
-- 1. REGION TABLE
-- =============================================

CREATE TABLE Region
(
    RegionID INT IDENTITY(1,1) NOT NULL,
    RegionName VARCHAR(100) NOT NULL,

    CONSTRAINT PK_Region
        PRIMARY KEY (RegionID),

    CONSTRAINT UQ_Region_RegionName
        UNIQUE (RegionName)
)


-- =============================================
-- 2. CARRIER TABLE
-- =============================================

CREATE TABLE Carrier
(
    CarrierID INT IDENTITY(1,1) NOT NULL,
    CarrierName VARCHAR(100) NOT NULL,

    CONSTRAINT PK_Carrier
        PRIMARY KEY (CarrierID),

    CONSTRAINT UQ_Carrier_CarrierName
        UNIQUE (CarrierName)
)


-- =============================================
-- 3. CUSTOMER TABLE
-- =============================================

CREATE TABLE Customer
(
    CustomerID INT IDENTITY(1,1) NOT NULL,
    CustomerName VARCHAR(100) NOT NULL,
    Email VARCHAR(150),
    Phone VARCHAR(20),

    CONSTRAINT PK_Customer
        PRIMARY KEY (CustomerID),

    CONSTRAINT UQ_Customer_Email
        UNIQUE (Email)
)


-- =============================================
-- 4. HUB TABLE
-- =============================================

CREATE TABLE Hub
(
    HubID INT IDENTITY(1,1) NOT NULL,
    HubName VARCHAR(100) NOT NULL,
    RegionID INT NOT NULL,
    IsCentralDepot BIT NOT NULL
        CONSTRAINT DF_Hub_IsCentralDepot DEFAULT 0,

    CONSTRAINT PK_Hub
        PRIMARY KEY (HubID),

    CONSTRAINT UQ_Hub_HubName
        UNIQUE (HubName),

    CONSTRAINT FK_Hub_Region
        FOREIGN KEY (RegionID)
        REFERENCES Region(RegionID)
)


-- Only one central depot is allowed

CREATE UNIQUE INDEX UX_Hub_CentralDepot
ON Hub(IsCentralDepot)
WHERE IsCentralDepot = 1


-- =============================================
-- 5. EMPLOYEE TABLE
-- =============================================

CREATE TABLE Employee
(
    EmployeeID INT IDENTITY(1,1) NOT NULL,
    EmployeeName VARCHAR(100) NOT NULL,
    HubID INT NOT NULL,
    SupervisorID INT NULL,

    CONSTRAINT PK_Employee
        PRIMARY KEY (EmployeeID),

    CONSTRAINT FK_Employee_Hub
        FOREIGN KEY (HubID)
        REFERENCES Hub(HubID),

    CONSTRAINT FK_Employee_Supervisor
        FOREIGN KEY (SupervisorID)
        REFERENCES Employee(EmployeeID),

    CONSTRAINT CK_Employee_NoSelfSupervisor
        CHECK (EmployeeID <> SupervisorID)
)


-- =============================================
-- 6. SHIPMENT TABLE
-- =============================================

CREATE TABLE Shipment
(
    ShipmentID INT IDENTITY(1,1) NOT NULL,
    TrackingNumber VARCHAR(50) NOT NULL,
    CustomerID INT NOT NULL,
    CarrierID INT NOT NULL,
    OriginHubID INT NOT NULL,
    DestinationHubID INT NOT NULL,

    ShipmentDate DATE NOT NULL,
    ExpectedDeliveryDate DATE NOT NULL,
    ActualDeliveryDate DATE NULL,

    Weight DECIMAL(10,2) NOT NULL,

    Status VARCHAR(30) NOT NULL
        CONSTRAINT DF_Shipment_Status DEFAULT 'Booked',

    CONSTRAINT PK_Shipment
        PRIMARY KEY (ShipmentID),

    CONSTRAINT UQ_Shipment_TrackingNumber
        UNIQUE (TrackingNumber),

    CONSTRAINT FK_Shipment_Customer
        FOREIGN KEY (CustomerID)
        REFERENCES Customer(CustomerID),

    CONSTRAINT FK_Shipment_Carrier
        FOREIGN KEY (CarrierID)
        REFERENCES Carrier(CarrierID),

    CONSTRAINT FK_Shipment_OriginHub
        FOREIGN KEY (OriginHubID)
        REFERENCES Hub(HubID),

    CONSTRAINT FK_Shipment_DestinationHub
        FOREIGN KEY (DestinationHubID)
        REFERENCES Hub(HubID),

    CONSTRAINT CK_Shipment_Weight
        CHECK (Weight > 0),

    CONSTRAINT CK_Shipment_DifferentHubs
        CHECK (OriginHubID <> DestinationHubID),

    CONSTRAINT CK_Shipment_DeliveryDates
        CHECK
        (
            ExpectedDeliveryDate >= ShipmentDate
            AND
            (
                ActualDeliveryDate IS NULL
                OR ActualDeliveryDate >= ShipmentDate
            )
        ),

    CONSTRAINT CK_Shipment_Status
        CHECK
        (
            Status IN
            (
                'Booked',
                'In Transit',
                'Delivered',
                'Delayed',
                'Cancelled'
            )
        )
)


-- =============================================
-- 7. DELIVERY EVENT TABLE
-- =============================================

CREATE TABLE DeliveryEvent
(
    EventID INT IDENTITY(1,1) NOT NULL,
    ShipmentID INT NOT NULL,
    HubID INT NOT NULL,

    EventType VARCHAR(50) NOT NULL,
    EventDateTime DATETIME2 NOT NULL,

    Remarks VARCHAR(255),

    CONSTRAINT PK_DeliveryEvent
        PRIMARY KEY (EventID),

    CONSTRAINT FK_DeliveryEvent_Shipment
        FOREIGN KEY (ShipmentID)
        REFERENCES Shipment(ShipmentID),

    CONSTRAINT FK_DeliveryEvent_Hub
        FOREIGN KEY (HubID)
        REFERENCES Hub(HubID),

    CONSTRAINT CK_DeliveryEvent_EventType
        CHECK
        (
            EventType IN
            (
                'Picked Up',
                'Arrived',
                'Departed',
                'In Transit',
                'Out for Delivery',
                'Delivered',
                'Delayed'
            )
        )
)


-- =============================================
-- 8. HUB ROUTE TABLE
-- =============================================

CREATE TABLE HubRoute
(
    RouteID INT IDENTITY(1,1) NOT NULL,
    FromHubID INT NOT NULL,
    ToHubID INT NOT NULL,
    DistanceKM DECIMAL(10,2) NOT NULL,

    CONSTRAINT PK_HubRoute
        PRIMARY KEY (RouteID),

    CONSTRAINT FK_HubRoute_FromHub
        FOREIGN KEY (FromHubID)
        REFERENCES Hub(HubID),

    CONSTRAINT FK_HubRoute_ToHub
        FOREIGN KEY (ToHubID)
        REFERENCES Hub(HubID),

    CONSTRAINT UQ_HubRoute_FromTo
        UNIQUE (FromHubID, ToHubID),

    CONSTRAINT CK_HubRoute_DifferentHubs
        CHECK (FromHubID <> ToHubID),

    CONSTRAINT CK_HubRoute_Distance
        CHECK (DistanceKM > 0)
)


-- =============================================
-- 9. INDEXES
-- =============================================

CREATE INDEX IX_Shipment_CarrierID
ON Shipment(CarrierID)

CREATE INDEX IX_Shipment_OriginHubID
ON Shipment(OriginHubID)

CREATE INDEX IX_Shipment_DestinationHubID
ON Shipment(DestinationHubID)

CREATE INDEX IX_Shipment_CustomerID
ON Shipment(CustomerID)

CREATE INDEX IX_DeliveryEvent_ShipmentID
ON DeliveryEvent(ShipmentID)

CREATE INDEX IX_DeliveryEvent_HubID
ON DeliveryEvent(HubID)

CREATE INDEX IX_DeliveryEvent_EventDateTime
ON DeliveryEvent(EventDateTime)

CREATE INDEX IX_Employee_SupervisorID
ON Employee(SupervisorID)

CREATE INDEX IX_HubRoute_FromHubID
ON HubRoute(FromHubID)

CREATE INDEX IX_HubRoute_ToHubID
ON HubRoute(ToHubID)

-- =============================================
-- INSERTING DUMMY VALUES
-- =============================================

-- =============================================
-- 1. REGION DATA
-- =============================================

INSERT INTO Region (RegionName)
VALUES
('North'),
('South'),
('East'),
('West')


-- =============================================
-- 2. CARRIER DATA
-- =============================================

INSERT INTO Carrier (CarrierName)
VALUES
('Swift Logistics'),
('BlueDart Express'),
('Rapid Transport'),
('Global Freight'),
('Prime Carriers')


-- =============================================
-- 3. CUSTOMER DATA
-- =============================================

INSERT INTO Customer (CustomerName, Email, Phone)
VALUES
('Arun Kumar', 'arun@gmail.com', '9876543210'),
('Priya Sharma', 'priya@gmail.com', '9876543211'),
('Rahul Verma', 'rahul@gmail.com', '9876543212'),
('Sneha Patel', 'sneha@gmail.com', '9876543213'),
('Vikram Singh', 'vikram@gmail.com', '9876543214'),
('Ananya Rao', 'ananya@gmail.com', '9876543215')


-- =============================================
-- 4. HUB DATA
-- =============================================

INSERT INTO Hub (HubName, RegionID, IsCentralDepot)
VALUES
('Central Depot', 1, 1),
('North Hub', 1, 0),
('South Hub', 2, 0),
('East Hub', 3, 0),
('West Hub', 4, 0),
('Metro Hub', 1, 0),
('Coastal Hub', 2, 0),
('Hill Hub', 3, 0)


-- =============================================
-- 5. EMPLOYEE DATA
-- =============================================

-- Top-level employees

INSERT INTO Employee (EmployeeName, HubID, SupervisorID)
VALUES
('Rajesh Menon', 1, NULL),
('Karthik Nair', 2, NULL),
('Meera Iyer', 3, NULL)

-- Second-level employees

INSERT INTO Employee (EmployeeName, HubID, SupervisorID)
VALUES
('Arjun Das', 1, 1),
('Divya Reddy', 2, 1),
('Sanjay Kumar', 4, 2),
('Neha Kapoor', 5, 3)

-- Third-level employee

INSERT INTO Employee (EmployeeName, HubID, SupervisorID)
VALUES
('Rohan Shah', 6, 4)


-- =============================================
-- 6. SHIPMENT DATA
-- =============================================

INSERT INTO Shipment
(
    TrackingNumber,
    CustomerID,
    CarrierID,
    OriginHubID,
    DestinationHubID,
    ShipmentDate,
    ExpectedDeliveryDate,
    ActualDeliveryDate,
    Weight,
    Status
)
VALUES
-- September shipments

('TRK1001', 1, 1, 1, 2, '2026-09-02', '2026-09-05', '2026-09-08', 12.50, 'Delayed'),

('TRK1002', 2, 1, 1, 3, '2026-09-04', '2026-09-08', '2026-09-08', 8.20, 'Delivered'),

('TRK1003', 3, 2, 2, 4, '2026-09-07', '2026-09-10', '2026-09-15', 15.75, 'Delayed'),

('TRK1004', 4, 2, 1, 5, '2026-09-10', '2026-09-14', '2026-09-16', 6.50, 'Delayed'),

('TRK1005', 5, 3, 3, 6, '2026-09-12', '2026-09-16', '2026-09-15', 20.00, 'Delivered'),

('TRK1006', 6, 3, 1, 7, '2026-09-15', '2026-09-19', '2026-09-23', 10.25, 'Delayed'),

('TRK1007', 1, 4, 4, 2, '2026-09-18', '2026-09-22', '2026-09-22', 5.00, 'Delivered'),

('TRK1008', 2, 4, 5, 3, '2026-09-20', '2026-09-24', '2026-09-29', 18.50, 'Delayed'),

('TRK1009', 3, 5, 6, 4, '2026-09-22', '2026-09-26', NULL, 7.80, 'In Transit'),

('TRK1010', 4, 5, 1, 6, '2026-09-25', '2026-09-29', '2026-09-28', 9.50, 'Delivered'),


-- October shipments

('TRK1011', 5, 1, 2, 7, '2026-10-02', '2026-10-06', '2026-10-10', 11.00, 'Delayed'),

('TRK1012', 6, 2, 1, 4, '2026-10-05', '2026-10-09', '2026-10-09', 14.25, 'Delivered'),

('TRK1013', 1, 3, 3, 5, '2026-10-08', '2026-10-12', '2026-10-17', 16.00, 'Delayed'),

('TRK1014', 2, 4, 4, 6, '2026-10-11', '2026-10-15', '2026-10-14', 8.75, 'Delivered'),

('TRK1015', 3, 5, 5, 2, '2026-10-14', '2026-10-18', NULL, 13.50, 'In Transit'),

('TRK1016', 4, 1, 1, 3, '2026-10-17', '2026-10-21', '2026-10-25', 19.25, 'Delayed'),

('TRK1017', 5, 2, 2, 6, '2026-10-20', '2026-10-24', '2026-10-26', 6.80, 'Delayed'),

('TRK1018', 6, 3, 1, 7, '2026-10-23', '2026-10-27', '2026-10-27', 10.50, 'Delivered'),

('TRK1019', 1, 4, 6, 5, '2026-10-26', '2026-10-30', NULL, 12.00, 'In Transit'),

('TRK1020', 2, 5, 1, 4, '2026-10-28', '2026-11-01', NULL, 17.50, 'In Transit'),

-- Shipment going to Hill Hub

('TRK1021', 3, 5, 4, 8, '2026-10-30', '2026-11-03', NULL, 9.00, 'In Transit')


-- =============================================
-- 7. DELIVERY EVENT DATA
-- =============================================

INSERT INTO DeliveryEvent
(
    ShipmentID,
    HubID,
    EventType,
    EventDateTime,
    Remarks
)
VALUES

-- September events

(1, 1, 'Picked Up', '2026-09-02 08:00:00', 'Shipment collected'),
(1, 2, 'Arrived', '2026-09-08 10:00:00', 'Delayed arrival'),

(2, 1, 'Picked Up', '2026-09-04 09:00:00', 'Shipment collected'),
(2, 3, 'Delivered', '2026-09-08 15:00:00', 'Delivered on time'),

(3, 2, 'Departed', '2026-09-08 11:00:00', 'Left North Hub'),
(3, 4, 'Delayed', '2026-09-15 12:00:00', 'Weather delay'),

(4, 1, 'Picked Up', '2026-09-10 10:00:00', 'Shipment collected'),
(4, 5, 'Delivered', '2026-09-16 16:00:00', 'Delivered late'),

(5, 3, 'Picked Up', '2026-09-12 08:00:00', 'Shipment collected'),
(5, 6, 'Delivered', '2026-09-15 14:00:00', 'Delivered early'),

(6, 1, 'Departed', '2026-09-16 09:00:00', 'Shipment dispatched'),
(6, 7, 'Delayed', '2026-09-23 13:00:00', 'Delivery delayed'),

(7, 4, 'Picked Up', '2026-09-18 09:00:00', 'Shipment collected'),
(7, 2, 'Delivered', '2026-09-22 12:00:00', 'Delivered on time'),

(8, 5, 'Picked Up', '2026-09-20 08:00:00', 'Shipment collected'),
(8, 3, 'Delivered', '2026-09-29 17:00:00', 'Delivered late'),

(9, 6, 'Picked Up', '2026-09-22 10:00:00', 'Shipment collected'),
(9, 4, 'In Transit', '2026-09-26 11:00:00', 'Awaiting next movement'),

(10, 1, 'Picked Up', '2026-09-25 09:00:00', 'Shipment collected'),
(10, 6, 'Delivered', '2026-09-28 15:00:00', 'Delivered early'),


-- October events

(11, 2, 'Picked Up', '2026-10-02 08:00:00', 'Shipment collected'),
(11, 7, 'Delivered', '2026-10-10 16:00:00', 'Delivered late'),

(12, 1, 'Picked Up', '2026-10-05 09:00:00', 'Shipment collected'),
(12, 4, 'Delivered', '2026-10-09 14:00:00', 'Delivered on time'),

(13, 3, 'Picked Up', '2026-10-08 10:00:00', 'Shipment collected'),
(13, 5, 'Delivered', '2026-10-17 15:00:00', 'Delivered late'),

(14, 4, 'Picked Up', '2026-10-11 09:00:00', 'Shipment collected'),
(14, 6, 'Delivered', '2026-10-14 12:00:00', 'Delivered early'),

(15, 5, 'Picked Up', '2026-10-14 11:00:00', 'Shipment collected'),
(15, 2, 'In Transit', '2026-10-18 13:00:00', 'Awaiting dispatch'),

(16, 1, 'Picked Up', '2026-10-17 08:00:00', 'Shipment collected'),
(16, 3, 'Delayed', '2026-10-25 17:00:00', 'Delivery delayed'),

(17, 2, 'Picked Up', '2026-10-20 09:00:00', 'Shipment collected'),
(17, 6, 'Delivered', '2026-10-26 14:00:00', 'Delivered late'),

(18, 1, 'Picked Up', '2026-10-23 08:00:00', 'Shipment collected'),
(18, 7, 'Delivered', '2026-10-27 16:00:00', 'Delivered on time'),

(19, 6, 'Picked Up', '2026-10-26 10:00:00', 'Shipment collected'),
(19, 5, 'In Transit', '2026-10-30 11:00:00', 'Awaiting delivery'),

(20, 1, 'Picked Up', '2026-10-28 09:00:00', 'Shipment collected'),
(20, 4, 'In Transit', '2026-11-01 12:00:00', 'Shipment in transit'),

(21, 4, 'Picked Up', '2026-10-30 08:00:00', 'Shipment collected'),
(21, 8, 'In Transit', '2026-11-03 10:00:00', 'Reached Hill Hub')


-- =============================================
-- 8. HUB ROUTE DATA
-- =============================================

INSERT INTO HubRoute
(
    FromHubID,
    ToHubID,
    DistanceKM
)
VALUES
-- Central depot connections

(1, 2, 250),
(1, 3, 400),
(1, 4, 350),
(1, 5, 300),

-- Additional connections

(2, 6, 120),
(3, 7, 180),
(4, 8, 200),

-- Multi-level route connections

(6, 4, 150),
(7, 5, 220),
(5, 8, 280)

SELECT * FROM Region
SELECT * FROM Carrier
SELECT * FROM Customer
SELECT * FROM Hub
SELECT * FROM Employee
SELECT * FROM Shipment
SELECT * FROM DeliveryEvent
SELECT * FROM HubRoute

-- ==================================
-- TASK 1
-- ==================================

-- =============================================
-- QUERY 1
-- Find shipments delayed by more than 2 days.
-- Show tracking number, carrier and customer.
-- JOIN TYPE: INNER JOIN
-- =============================================

SELECT
    S.TrackingNumber,
    C.CarrierName,
    CU.CustomerName,
    S.ExpectedDeliveryDate,
    S.ActualDeliveryDate,
    DATEDIFF(DAY, S.ExpectedDeliveryDate, S.ActualDeliveryDate)
        AS DelayDays
FROM Shipment S
INNER JOIN Carrier C
    ON S.CarrierID = C.CarrierID
INNER JOIN Customer CU
    ON S.CustomerID = CU.CustomerID
WHERE
    S.ActualDeliveryDate IS NOT NULL
    AND DATEDIFF(DAY, S.ExpectedDeliveryDate, S.ActualDeliveryDate) > 2;


-- =============================================
-- QUERY 2
-- Display all shipments with their carrier names
-- and shipment status.
-- JOIN TYPE: INNER JOIN
-- =============================================

SELECT
    S.ShipmentID,
    S.TrackingNumber,
    C.CarrierName,
    S.Status,
    S.ShipmentDate
FROM Shipment S
INNER JOIN Carrier C
    ON S.CarrierID = C.CarrierID
ORDER BY S.ShipmentID;


-- =============================================
-- QUERY 3
-- Display all customers and their shipments.
-- Include customers even if they have no shipments.
-- JOIN TYPE: LEFT JOIN
-- =============================================

SELECT
    CU.CustomerID,
    CU.CustomerName,
    S.TrackingNumber,
    S.Status
FROM Customer CU
LEFT JOIN Shipment S
    ON CU.CustomerID = S.CustomerID
ORDER BY CU.CustomerID;


-- =============================================
-- QUERY 4
-- Find hubs that have no outbound shipments.
-- JOIN TYPE: LEFT JOIN
-- =============================================

SELECT
    H.HubID,
    H.HubName
FROM Hub H
LEFT JOIN Shipment S
    ON H.HubID = S.OriginHubID
WHERE S.ShipmentID IS NULL;


-- =============================================
-- QUERY 5
-- Find hubs that have no inbound shipments.
-- JOIN TYPE: LEFT JOIN
-- =============================================

SELECT
    H.HubID,
    H.HubName
FROM Hub H
LEFT JOIN Shipment S
    ON H.HubID = S.DestinationHubID
WHERE S.ShipmentID IS NULL;


-- =============================================
-- QUERY 6
-- Display employees with their supervisors.
-- JOIN TYPE: SELF JOIN
-- =============================================

SELECT
    E.EmployeeID,
    E.EmployeeName,
    M.EmployeeName AS SupervisorName
FROM Employee E
LEFT JOIN Employee M
    ON E.SupervisorID = M.EmployeeID
ORDER BY E.EmployeeID;


-- =============================================
-- QUERY 7
-- Display all available hub-to-hub routes
-- with source and destination hub names.
-- JOIN TYPE: INNER JOIN
-- =============================================

SELECT
    HR.RouteID,
    H1.HubName AS FromHub,
    H2.HubName AS ToHub,
    HR.DistanceKM
FROM HubRoute HR
INNER JOIN Hub H1
    ON HR.FromHubID = H1.HubID
INNER JOIN Hub H2
    ON HR.ToHubID = H2.HubID
ORDER BY HR.RouteID;


-- =============================================
-- QUERY 8
-- Compare inbound and outbound shipment counts
-- for every hub.
-- JOIN TYPE: FULL OUTER JOIN
-- =============================================

SELECT
    COALESCE(O.HubID, I.HubID) AS HubID,
    H.HubName,
    ISNULL(O.OutboundCount, 0) AS OutboundShipments,
    ISNULL(I.InboundCount, 0) AS InboundShipments
FROM
(
    SELECT
        OriginHubID AS HubID,
        COUNT(*) AS OutboundCount
    FROM Shipment
    GROUP BY OriginHubID
) O
FULL OUTER JOIN
(
    SELECT
        DestinationHubID AS HubID,
        COUNT(*) AS InboundCount
    FROM Shipment
    GROUP BY DestinationHubID
) I
    ON O.HubID = I.HubID
INNER JOIN Hub H
    ON H.HubID = COALESCE(O.HubID, I.HubID)
ORDER BY HubID;


-- =============================================
-- QUERY 9
-- Display shipment delivery events with
-- shipment tracking numbers and hub names.
-- JOIN TYPE: INNER JOIN
-- =============================================

SELECT
    S.TrackingNumber,
    H.HubName,
    DE.EventType,
    DE.EventDateTime,
    DE.Remarks
FROM DeliveryEvent DE
INNER JOIN Shipment S
    ON DE.ShipmentID = S.ShipmentID
INNER JOIN Hub H
    ON DE.HubID = H.HubID
ORDER BY DE.EventDateTime;


-- =============================================
-- QUERY 10
-- Display employees, their supervisors
-- and their supervisors' supervisors.
-- JOIN TYPE: MULTIPLE SELF JOINS
-- =============================================

SELECT
    E.EmployeeName AS Employee,
    M.EmployeeName AS Supervisor,
    SM.EmployeeName AS SeniorSupervisor
FROM Employee E
LEFT JOIN Employee M
    ON E.SupervisorID = M.EmployeeID
LEFT JOIN Employee SM
    ON M.SupervisorID = SM.EmployeeID
ORDER BY E.EmployeeID;


-- ==============================================
-- TASK 2
-- ==============================================


USE LogisticsShipmentAnalysis

-- =============================================
-- QUERY 1
-- Find carriers whose average delivery delay
-- is above the overall average delay.
-- OPERATOR: EXISTS
-- CORRELATED SUBQUERY
-- =============================================

SELECT
    C.CarrierID,
    C.CarrierName,
    (
        SELECT AVG(CAST(
            DATEDIFF(DAY, S.ExpectedDeliveryDate, S.ActualDeliveryDate)
            AS DECIMAL(10,2)))
        FROM Shipment S
        WHERE S.CarrierID = C.CarrierID
          AND S.ActualDeliveryDate IS NOT NULL
    ) AS AverageDelay
FROM Carrier C
WHERE EXISTS
(
    SELECT 1
    FROM Shipment S
    WHERE S.CarrierID = C.CarrierID
      AND S.ActualDeliveryDate IS NOT NULL
    GROUP BY S.CarrierID
    HAVING AVG(CAST(
        DATEDIFF(DAY, S.ExpectedDeliveryDate, S.ActualDeliveryDate)
        AS DECIMAL(10,2)))
        >
        (
            SELECT AVG(CAST(
                DATEDIFF(DAY, S2.ExpectedDeliveryDate, S2.ActualDeliveryDate)
                AS DECIMAL(10,2)))
            FROM Shipment S2
            WHERE S2.ActualDeliveryDate IS NOT NULL
        )
);


-- =============================================
-- QUERY 2
-- Find carriers whose average delay is greater
-- than ANY value returned by the subquery.
-- OPERATOR: ANY
-- CORRELATED SCALAR SUBQUERY
-- =============================================

SELECT
    C.CarrierID,
    C.CarrierName,
    (
        SELECT AVG(CAST(
            DATEDIFF(DAY, S.ExpectedDeliveryDate, S.ActualDeliveryDate)
            AS DECIMAL(10,2)))
        FROM Shipment S
        WHERE S.CarrierID = C.CarrierID
          AND S.ActualDeliveryDate IS NOT NULL
    ) AS AverageDelay
FROM Carrier C
WHERE
(
    SELECT AVG(CAST(
        DATEDIFF(DAY, S.ExpectedDeliveryDate, S.ActualDeliveryDate)
        AS DECIMAL(10,2)))
    FROM Shipment S
    WHERE S.CarrierID = C.CarrierID
      AND S.ActualDeliveryDate IS NOT NULL
)
>
ANY
(
    SELECT AVG(CAST(
        DATEDIFF(DAY, S2.ExpectedDeliveryDate, S2.ActualDeliveryDate)
        AS DECIMAL(10,2)))
    FROM Shipment S2
    WHERE S2.ActualDeliveryDate IS NOT NULL
);


-- =============================================
-- QUERY 3
-- Find carriers whose average delay is greater
-- than ALL values returned by the subquery.
-- OPERATOR: ALL
-- CORRELATED SCALAR SUBQUERY
-- =============================================

SELECT
    C.CarrierID,
    C.CarrierName,
    (
        SELECT AVG(CAST(
            DATEDIFF(DAY, S.ExpectedDeliveryDate, S.ActualDeliveryDate)
            AS DECIMAL(10,2)))
        FROM Shipment S
        WHERE S.CarrierID = C.CarrierID
          AND S.ActualDeliveryDate IS NOT NULL
    ) AS AverageDelay
FROM Carrier C
WHERE
(
    SELECT AVG(CAST(
        DATEDIFF(DAY, S.ExpectedDeliveryDate, S.ActualDeliveryDate)
        AS DECIMAL(10,2)))
    FROM Shipment S
    WHERE S.CarrierID = C.CarrierID
      AND S.ActualDeliveryDate IS NOT NULL
)
>
ALL
(
    SELECT AVG(CAST(
        DATEDIFF(DAY, S2.ExpectedDeliveryDate, S2.ActualDeliveryDate)
        AS DECIMAL(10,2)))
    FROM Shipment S2
    WHERE S2.ActualDeliveryDate IS NOT NULL
);


-- ================================
-- TASK 3
-- ================================


USE LogisticsShipmentAnalysis

-- =============================================
-- QUERY 1: UNION
-- Find all hubs that recorded delivery events
-- in either September or October 2026.
-- =============================================

SELECT
    H.HubID,
    H.HubName
FROM DeliveryEvent DE
INNER JOIN Hub H
    ON DE.HubID = H.HubID
WHERE DE.EventDateTime >= '2026-09-01'
  AND DE.EventDateTime < '2026-10-01'

UNION

SELECT
    H.HubID,
    H.HubName
FROM DeliveryEvent DE
INNER JOIN Hub H
    ON DE.HubID = H.HubID
WHERE DE.EventDateTime >= '2026-10-01'
  AND DE.EventDateTime < '2026-11-01'

ORDER BY HubID;


-- =============================================
-- QUERY 2: INTERSECT
-- Find hubs that recorded delivery events
-- in both September and October 2026.
-- =============================================

SELECT
    H.HubID,
    H.HubName
FROM DeliveryEvent DE
INNER JOIN Hub H
    ON DE.HubID = H.HubID
WHERE DE.EventDateTime >= '2026-09-01'
  AND DE.EventDateTime < '2026-10-01'

INTERSECT

SELECT
    H.HubID,
    H.HubName
FROM DeliveryEvent DE
INNER JOIN Hub H
    ON DE.HubID = H.HubID
WHERE DE.EventDateTime >= '2026-10-01'
  AND DE.EventDateTime < '2026-11-01'

ORDER BY HubID;


-- =============================================
-- QUERY 3: EXCEPT
-- Find hubs that recorded events in September
-- but did not record events in October.
-- =============================================

SELECT
    H.HubID,
    H.HubName
FROM DeliveryEvent DE
INNER JOIN Hub H
    ON DE.HubID = H.HubID
WHERE DE.EventDateTime >= '2026-09-01'
  AND DE.EventDateTime < '2026-10-01'

EXCEPT

SELECT
    H.HubID,
    H.HubName
FROM DeliveryEvent DE
INNER JOIN Hub H
    ON DE.HubID = H.HubID
WHERE DE.EventDateTime >= '2026-10-01'
  AND DE.EventDateTime < '2026-11-01'

ORDER BY HubID;


-- =============================================
-- QUERY 4: REVERSE EXCEPT
-- Find hubs that recorded events in October
-- but did not record events in September.
-- =============================================

SELECT
    H.HubID,
    H.HubName
FROM DeliveryEvent DE
INNER JOIN Hub H
    ON DE.HubID = H.HubID
WHERE DE.EventDateTime >= '2026-10-01'
  AND DE.EventDateTime < '2026-11-01'

EXCEPT

SELECT
    H.HubID,
    H.HubName
FROM DeliveryEvent DE
INNER JOIN Hub H
    ON DE.HubID = H.HubID
WHERE DE.EventDateTime >= '2026-09-01'
  AND DE.EventDateTime < '2026-10-01'

ORDER BY HubID;


-- =============================================
-- QUERY 5: UNION ALL
-- Display all hub activity from September
-- and October without removing duplicates.
-- =============================================

SELECT
    H.HubID,
    H.HubName,
    'September' AS ActivityMonth
FROM DeliveryEvent DE
INNER JOIN Hub H
    ON DE.HubID = H.HubID
WHERE DE.EventDateTime >= '2026-09-01'
  AND DE.EventDateTime < '2026-10-01'

UNION ALL

SELECT
    H.HubID,
    H.HubName,
    'October' AS ActivityMonth
FROM DeliveryEvent DE
INNER JOIN Hub H
    ON DE.HubID = H.HubID
WHERE DE.EventDateTime >= '2026-10-01'
  AND DE.EventDateTime < '2026-11-01'

ORDER BY HubID, ActivityMonth;

-- ================================
-- TASK 4
-- ================================


USE LogisticsShipmentAnalysis

-- =============================================
-- QUERY 1
-- Rank carriers based on average delivery delay
-- within each destination region.
--
-- WINDOW FUNCTIONS:
-- RANK()
-- DENSE_RANK()
-- NTILE()
-- =============================================

WITH CarrierPerformance AS
(
    SELECT
        R.RegionID,
        R.RegionName,
        C.CarrierID,
        C.CarrierName,

        COUNT(S.ShipmentID) AS TotalShipments,

        AVG(CAST(
            DATEDIFF(
                DAY,
                S.ExpectedDeliveryDate,
                S.ActualDeliveryDate
            ) AS DECIMAL(10,2)
        )) AS AverageDelay

    FROM Shipment S

    INNER JOIN Carrier C
        ON S.CarrierID = C.CarrierID

    INNER JOIN Hub H
        ON S.DestinationHubID = H.HubID

    INNER JOIN Region R
        ON H.RegionID = R.RegionID

    WHERE S.ActualDeliveryDate IS NOT NULL

    GROUP BY
        R.RegionID,
        R.RegionName,
        C.CarrierID,
        C.CarrierName
)

SELECT
    RegionName,
    CarrierName,
    TotalShipments,
    AverageDelay,

    RANK() OVER
    (
        PARTITION BY RegionID
        ORDER BY AverageDelay ASC
    ) AS CarrierRank,

    DENSE_RANK() OVER
    (
        PARTITION BY RegionID
        ORDER BY AverageDelay ASC
    ) AS DenseCarrierRank,

    NTILE(4) OVER
    (
        PARTITION BY RegionID
        ORDER BY AverageDelay ASC
    ) AS PerformanceQuartile

FROM CarrierPerformance

ORDER BY
    RegionID,
    AverageDelay;


-- ====================================
-- TASK 5
-- ====================================

USE LogisticsShipmentAnalysis;

WITH RouteHierarchy AS
(
    -- Anchor member: Start from the Central Depot
    SELECT
        H.HubID,
        H.HubName,
        CAST(H.HubName AS VARCHAR(MAX)) AS RoutePath,

        CAST(
            '/' + CAST(H.HubID AS VARCHAR(10)) + '/'
            AS VARCHAR(MAX)
        ) AS VisitedHubs,

        CAST(0 AS INT) AS RouteLevel,

        CAST(0 AS DECIMAL(18,2)) AS TotalDistance

    FROM Hub H
    WHERE H.IsCentralDepot = 1

    UNION ALL

    -- Recursive member: Follow routes to the next hub
    SELECT
        NextHub.HubID,
        NextHub.HubName,

        CAST(
            RH.RoutePath + ' -> ' + NextHub.HubName
            AS VARCHAR(MAX)
        ) AS RoutePath,

        CAST(
            RH.VisitedHubs
            + CAST(NextHub.HubID AS VARCHAR(10))
            + '/'
            AS VARCHAR(MAX)
        ) AS VisitedHubs,

        CAST(RH.RouteLevel + 1 AS INT) AS RouteLevel,

        CAST(
            RH.TotalDistance
            + CAST(HR.DistanceKM AS DECIMAL(18,2))
            AS DECIMAL(18,2)
        ) AS TotalDistance

    FROM RouteHierarchy RH

    INNER JOIN HubRoute HR
        ON RH.HubID = HR.FromHubID

    INNER JOIN Hub NextHub
        ON HR.ToHubID = NextHub.HubID

    -- Prevent revisiting a hub
    WHERE CHARINDEX(
        '/' + CAST(NextHub.HubID AS VARCHAR(10)) + '/',
        RH.VisitedHubs
    ) = 0
)

SELECT
    HubID,
    HubName,
    RoutePath,
    RouteLevel,
    TotalDistance
FROM RouteHierarchy
ORDER BY RoutePath

OPTION (MAXRECURSION 100);

-- =================================
-- REWRITING as CTEs
-- =================================

-- =============================================
-- QUERY 1: Completed shipments delayed by
-- more than 2 days
-- Original: Task 1 - INNER JOIN
-- =============================================

WITH ShipmentDelays AS
(
    SELECT
        S.ShipmentID,
        S.TrackingNumber,
        C.CarrierName,
        CU.CustomerName,
        S.ExpectedDeliveryDate,
        S.ActualDeliveryDate,

        DATEDIFF(
            DAY,
            S.ExpectedDeliveryDate,
            S.ActualDeliveryDate
        ) AS DelayDays

    FROM Shipment S

    INNER JOIN Carrier C
        ON S.CarrierID = C.CarrierID

    INNER JOIN Customer CU
        ON S.CustomerID = CU.CustomerID

    WHERE S.ActualDeliveryDate IS NOT NULL
)

SELECT
    ShipmentID,
    TrackingNumber,
    CarrierName,
    CustomerName,
    ExpectedDeliveryDate,
    ActualDeliveryDate,
    DelayDays
FROM ShipmentDelays
WHERE DelayDays > 2
ORDER BY DelayDays DESC;


-- =============================================
-- QUERY 2: Display all customers and their
-- shipments, including customers without shipments
-- Original: Task 1 - LEFT JOIN
-- =============================================

WITH CustomerShipmentDetails AS
(
    SELECT
        CU.CustomerID,
        CU.CustomerName,
        CU.Email,
        S.ShipmentID,
        S.TrackingNumber,
        S.Status,
        S.ShipmentDate

    FROM Customer CU

    LEFT JOIN Shipment S
        ON CU.CustomerID = S.CustomerID
)

SELECT
    CustomerID,
    CustomerName,
    Email,
    ShipmentID,
    TrackingNumber,
    Status,
    ShipmentDate
FROM CustomerShipmentDetails
ORDER BY CustomerID;


-- =============================================
-- QUERY 3: Outbound and inbound shipment counts
-- for each hub
-- Original: Task 1 - FULL OUTER JOIN
-- =============================================

WITH OutboundCounts AS
(
    SELECT
        OriginHubID AS HubID,
        COUNT(*) AS OutboundShipments
    FROM Shipment
    GROUP BY OriginHubID
),

InboundCounts AS
(
    SELECT
        DestinationHubID AS HubID,
        COUNT(*) AS InboundShipments
    FROM Shipment
    GROUP BY DestinationHubID
),

HubShipmentCounts AS
(
    SELECT
        COALESCE(O.HubID, I.HubID) AS HubID,
        ISNULL(O.OutboundShipments, 0) AS OutboundShipments,
        ISNULL(I.InboundShipments, 0) AS InboundShipments

    FROM OutboundCounts O

    FULL OUTER JOIN InboundCounts I
        ON O.HubID = I.HubID
)

SELECT
    H.HubID,
    H.HubName,
    HSC.OutboundShipments,
    HSC.InboundShipments
FROM HubShipmentCounts HSC

INNER JOIN Hub H
    ON HSC.HubID = H.HubID

ORDER BY H.HubID;
