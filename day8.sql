CREATE DATABASE BankFundsTransfer;


USE BankFundsTransfer;

-- =============================================
-- TABLE 1: BankAccount
-- =============================================

CREATE TABLE BankAccount
(
    AccountID INT IDENTITY(1,1) NOT NULL,
    AccountNumber VARCHAR(20) NOT NULL,
    AccountHolder VARCHAR(100) NOT NULL,
    Balance DECIMAL(18,2) NOT NULL,
    AccountStatus VARCHAR(20) NOT NULL
        CONSTRAINT DF_BankAccount_Status DEFAULT 'Active',
    CreatedAt DATETIME2 NOT NULL
        CONSTRAINT DF_BankAccount_CreatedAt DEFAULT SYSDATETIME(),

    CONSTRAINT PK_BankAccount
        PRIMARY KEY (AccountID),

    CONSTRAINT UQ_BankAccount_AccountNumber
        UNIQUE (AccountNumber),

    CONSTRAINT CK_BankAccount_Balance
        CHECK (Balance >= 0),

    CONSTRAINT CK_BankAccount_Status
        CHECK (AccountStatus IN ('Active', 'Frozen', 'Closed'))
);


-- =============================================
-- TABLE 2: FundTransfer
-- =============================================

CREATE TABLE FundTransfer
(
    TransferID INT IDENTITY(1,1) NOT NULL,
    FromAccountID INT NOT NULL,
    ToAccountID INT NOT NULL,
    Amount DECIMAL(18,2) NOT NULL,
    TransferDate DATETIME2 NOT NULL
        CONSTRAINT DF_FundTransfer_Date DEFAULT SYSDATETIME(),
    TransferStatus VARCHAR(20) NOT NULL
        CONSTRAINT DF_FundTransfer_Status DEFAULT 'Pending',

    CONSTRAINT PK_FundTransfer
        PRIMARY KEY (TransferID),

    CONSTRAINT FK_FundTransfer_FromAccount
        FOREIGN KEY (FromAccountID)
        REFERENCES BankAccount(AccountID),

    CONSTRAINT FK_FundTransfer_ToAccount
        FOREIGN KEY (ToAccountID)
        REFERENCES BankAccount(AccountID),

    CONSTRAINT CK_FundTransfer_Amount
        CHECK (Amount > 0),

    CONSTRAINT CK_FundTransfer_DifferentAccounts
        CHECK (FromAccountID <> ToAccountID),

    CONSTRAINT CK_FundTransfer_Status
        CHECK (TransferStatus IN ('Pending', 'Completed', 'Failed'))
);


-- =============================================
-- TABLE 3: AccountStatement
-- =============================================

CREATE TABLE AccountStatement
(
    StatementID BIGINT IDENTITY(1,1) NOT NULL,
    AccountID INT NOT NULL,
    TransferID INT NULL,
    TransactionType VARCHAR(20) NOT NULL,
    Amount DECIMAL(18,2) NOT NULL,
    TransactionDate DATETIME2 NOT NULL
        CONSTRAINT DF_AccountStatement_Date DEFAULT SYSDATETIME(),
    Description VARCHAR(255) NULL,

    CONSTRAINT PK_AccountStatement
        PRIMARY KEY (StatementID),

    CONSTRAINT FK_AccountStatement_Account
        FOREIGN KEY (AccountID)
        REFERENCES BankAccount(AccountID),

    CONSTRAINT FK_AccountStatement_Transfer
        FOREIGN KEY (TransferID)
        REFERENCES FundTransfer(TransferID),

    CONSTRAINT CK_AccountStatement_Amount
        CHECK (Amount > 0),

    CONSTRAINT CK_AccountStatement_Type
        CHECK (TransactionType IN
        ('Debit', 'Credit', 'Fee', 'Deposit', 'Withdrawal'))
);

-- ===========================
-- INSERT DUMMY VALUES
-- ===========================

-- INSERT BANK ACCOUNTS

INSERT INTO BankAccount
    (AccountNumber, AccountHolder, Balance, AccountStatus)
VALUES
    ('ACC1001', 'Arun Kumar', 50000.00, 'Active'),
    ('ACC1002', 'Rahul Sharma', 25000.00, 'Active'),
    ('ACC1003', 'Priya Nair', 75000.00, 'Active'),
    ('ACC1004', 'Karthik Raj', 10000.00, 'Frozen'),
    ('ACC1005', 'Sneha Iyer', 5000.00, 'Active');

-- INSERT INITIAL ACCOUNT STATEMENTS

INSERT INTO AccountStatement
    (AccountID, TransferID, TransactionType, Amount, Description)
VALUES
    (1, NULL, 'Deposit', 50000.00, 'Opening balance'),
    (2, NULL, 'Deposit', 25000.00, 'Opening balance'),
    (3, NULL, 'Deposit', 75000.00, 'Opening balance'),
    (4, NULL, 'Deposit', 10000.00, 'Opening balance'),
    (5, NULL, 'Deposit', 5000.00, 'Opening balance');


SELECT * FROM BankAccount;
SELECT * FROM FundTransfer;
SELECT * FROM AccountStatement;


-- =============================================
-- TASK 1: BANK FUNDS TRANSFER
-- =============================================

DECLARE @FromAccountID INT = 1;
DECLARE @ToAccountID INT = 2;
DECLARE @TransferAmount DECIMAL(18,2) = 5000.00;

DECLARE @FromBalance DECIMAL(18,2);
DECLARE @FromStatus VARCHAR(20);
DECLARE @ToStatus VARCHAR(20);
DECLARE @TransferID INT;

BEGIN TRY

    BEGIN TRANSACTION;

    -- 1. Validate different accounts

    IF @FromAccountID = @ToAccountID
        THROW 50001, 'Sender and receiver cannot be the same.', 1;


    -- 2. Validate sender account

    SELECT
        @FromBalance = Balance,
        @FromStatus = AccountStatus
    FROM BankAccount WITH (UPDLOCK, HOLDLOCK)
    WHERE AccountID = @FromAccountID;

    IF @@ROWCOUNT = 0
        THROW 50002, 'Sender account does not exist.', 1;


    -- 3. Validate receiver account

    SELECT
        @ToStatus = AccountStatus
    FROM BankAccount WITH (UPDLOCK, HOLDLOCK)
    WHERE AccountID = @ToAccountID;

    IF @@ROWCOUNT = 0
        THROW 50003, 'Receiver account does not exist.', 1;


    -- 4. Validate transfer amount

    IF @TransferAmount <= 0
        THROW 50004, 'Transfer amount must be greater than zero.', 1;


    -- 5. Validate account statuses

    IF @FromStatus <> 'Active'
        THROW 50005, 'Sender account is not active.', 1;

    IF @ToStatus <> 'Active'
        THROW 50006, 'Receiver account is not active.', 1;


    -- 6. Validate sufficient balance

    IF @FromBalance < @TransferAmount
        THROW 50007, 'Insufficient account balance.', 1;


    -- 7. Debit sender

    UPDATE BankAccount
    SET Balance = Balance - @TransferAmount
    WHERE AccountID = @FromAccountID;


    -- 8. Credit receiver

    UPDATE BankAccount
    SET Balance = Balance + @TransferAmount
    WHERE AccountID = @ToAccountID;


    -- 9. Insert transfer record

    INSERT INTO FundTransfer
    (
        FromAccountID,
        ToAccountID,
        Amount,
        TransferStatus
    )
    VALUES
    (
        @FromAccountID,
        @ToAccountID,
        @TransferAmount,
        'Completed'
    );

    SET @TransferID = SCOPE_IDENTITY();


    -- 10. Insert debit statement

    INSERT INTO AccountStatement
    (
        AccountID,
        TransferID,
        TransactionType,
        Amount,
        Description
    )
    VALUES
    (
        @FromAccountID,
        @TransferID,
        'Debit',
        @TransferAmount,
        'Funds transferred to another account'
    );


    -- 11. Insert credit statement

    INSERT INTO AccountStatement
    (
        AccountID,
        TransferID,
        TransactionType,
        Amount,
        Description
    )
    VALUES
    (
        @ToAccountID,
        @TransferID,
        'Credit',
        @TransferAmount,
        'Funds received from another account'
    );


    -- 12. Commit transaction

    COMMIT TRANSACTION;

    PRINT 'Transfer completed successfully.';
    PRINT 'Transfer ID: ' + CAST(@TransferID AS VARCHAR(20));


END TRY

BEGIN CATCH

    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;

    PRINT 'Transfer failed.';
    PRINT ERROR_MESSAGE();

    THROW;

END CATCH;


-- ===============
-- VERIFICATION
-- ===============


-- Check account balances

SELECT
    AccountID,
    AccountNumber,
    AccountHolder,
    Balance,
    AccountStatus
FROM BankAccount;


-- Check transfer history

SELECT *
FROM FundTransfer;


-- Check account statements

    SELECT *
    FROM AccountStatement
ORDER BY StatementID;

-- ==============================
-- TASK 2
-- ==============================

SET XACT_ABORT ON;

DECLARE @FromAccountID INT = 1;
DECLARE @ToAccountID INT = 2;
DECLARE @TransferAmount DECIMAL(18,2) = 3000.00;
DECLARE @TransactionState INT;

-- =============================================
-- BEFORE TRANSACTION
-- =============================================

PRINT 'BEFORE TRANSACTION';

SELECT
    AccountID,
    AccountHolder,
    Balance
FROM BankAccount
WHERE AccountID IN (@FromAccountID, @ToAccountID);


BEGIN TRY

    BEGIN TRANSACTION;

    -- STEP 1: Debit sender

    UPDATE BankAccount
    SET Balance = Balance - @TransferAmount
    WHERE AccountID = @FromAccountID;

    PRINT 'Sender debited successfully.';

    -- STEP 2: Force an intentional failure

    THROW 50010, 'Simulated failure after debit.', 1;

    -- This statement will never execute

    UPDATE BankAccount
    SET Balance = Balance + @TransferAmount
    WHERE AccountID = @ToAccountID;

    COMMIT TRANSACTION;

END TRY

BEGIN CATCH

    -- STEP 3: Check transaction state

    SET @TransactionState = XACT_STATE();

    PRINT 'ERROR OCCURRED: ' + ERROR_MESSAGE();

    PRINT 'XACT_STATE: '
        + CAST(@TransactionState AS VARCHAR(10));

    -- STEP 4: Rollback transaction

    IF @TransactionState <> 0
    BEGIN
        ROLLBACK TRANSACTION;

        PRINT 'Transaction rolled back successfully.';
    END

    PRINT 'XACT_STATE AFTER ROLLBACK: '
        + CAST(XACT_STATE() AS VARCHAR(10));

END CATCH;


-- =============================================
-- AFTER TRANSACTION
-- =============================================

PRINT 'AFTER TRANSACTION';

SELECT
    AccountID,
    AccountHolder,
    Balance
FROM BankAccount
WHERE AccountID IN (@FromAccountID, @ToAccountID);


-- =================
-- TASK 3
-- =================

SET XACT_ABORT OFF;

DECLARE @FromAccountID INT = 1;
DECLARE @ToAccountID INT = 2;
DECLARE @TransferAmount DECIMAL(18,2) = 2000.00;
DECLARE @ProcessingFee DECIMAL(18,2) = 100.00;
DECLARE @TransferID INT;

BEGIN TRY

    BEGIN TRANSACTION;

    -- STEP 1: Debit sender

    UPDATE BankAccount
    SET Balance = Balance - @TransferAmount
    WHERE AccountID = @FromAccountID
      AND AccountStatus = 'Active'
      AND Balance >= @TransferAmount;

    IF @@ROWCOUNT = 0
        THROW 50020, 'Sender account invalid or insufficient balance.', 1;


    -- STEP 2: Credit receiver

    UPDATE BankAccount
    SET Balance = Balance + @TransferAmount
    WHERE AccountID = @ToAccountID
      AND AccountStatus = 'Active';

    IF @@ROWCOUNT = 0
        THROW 50021, 'Receiver account invalid or inactive.', 1;


    -- STEP 3: Create transfer record

    INSERT INTO FundTransfer
    (
        FromAccountID,
        ToAccountID,
        Amount,
        TransferStatus
    )
    VALUES
    (
        @FromAccountID,
        @ToAccountID,
        @TransferAmount,
        'Completed'
    );

    SET @TransferID = SCOPE_IDENTITY();


    -- STEP 4: Record debit and credit

    INSERT INTO AccountStatement
    (
        AccountID,
        TransferID,
        TransactionType,
        Amount,
        Description
    )
    VALUES
    (
        @FromAccountID,
        @TransferID,
        'Debit',
        @TransferAmount,
        'Funds transferred'
    ),
    (
        @ToAccountID,
        @TransferID,
        'Credit',
        @TransferAmount,
        'Funds received'
    );


    -- STEP 5: Create savepoint

    SAVE TRANSACTION TransferCompleted;

    PRINT 'Transfer completed successfully.';
    PRINT 'Savepoint created.';


    -- STEP 6: Attempt processing fee

    BEGIN TRY

        INSERT INTO AccountStatement
        (
            AccountID,
            TransferID,
            TransactionType,
            Amount,
            Description
        )
        VALUES
        (
            @FromAccountID,
            @TransferID,
            'ProcessingFee',
            @ProcessingFee,
            'Transfer processing fee'
        );

    END TRY

    BEGIN CATCH

        PRINT 'Fee operation failed.';
        PRINT ERROR_MESSAGE();

        IF XACT_STATE() = 1
        BEGIN
            ROLLBACK TRANSACTION TransferCompleted;

            PRINT 'Rolled back to savepoint.';
        END
        ELSE
        BEGIN
            THROW 50022,
                'Transaction cannot be partially rolled back.',
                1;
        END

    END CATCH;


    -- STEP 7: Commit remaining transaction

    COMMIT TRANSACTION;

    PRINT 'Main transaction committed successfully.';


END TRY

BEGIN CATCH

    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;

    PRINT 'Main transaction failed.';
    PRINT ERROR_MESSAGE();

    THROW;

END CATCH;



-- Check balances

SELECT
    AccountID,
    AccountHolder,
    Balance
FROM BankAccount
WHERE AccountID IN (1, 2);


-- Check transfer record

SELECT *
FROM FundTransfer
WHERE TransferID =
(
    SELECT MAX(TransferID)
    FROM FundTransfer
);


-- Check latest statement entries

SELECT TOP 5 *
FROM AccountStatement
ORDER BY StatementID DESC;


-- ===================================
-- TASK 4
-- ===================================


-- ==================
-- window 1
-- ==================
BEGIN TRY

    BEGIN TRANSACTION;

    -- Lock Arun's account (AccountID = 1)

    UPDATE BankAccount
    SET Balance = Balance
    WHERE AccountID = 1;

    PRINT 'Session 1 locked Arun account.';

    -- Give Session 2 time to lock Rahul's account

    WAITFOR DELAY '00:00:10';

    -- Request Rahul's account (AccountID = 2)

    UPDATE BankAccount
    SET Balance = Balance
    WHERE AccountID = 2;

    PRINT 'Session 1 locked Rahul account.';

    COMMIT TRANSACTION;

    PRINT 'Session 1 committed successfully.';

END TRY

BEGIN CATCH

    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;

    PRINT 'Session 1 error: ' + ERROR_MESSAGE();

END CATCH;


-- =========================
-- window 2
-- =========================

BEGIN TRY

    BEGIN TRANSACTION;

    -- Lock Rahul's account (AccountID = 2)

    UPDATE BankAccount
    SET Balance = Balance
    WHERE AccountID = 2;

    PRINT 'Session 2 locked Rahul account.';

    -- Wait before requesting Arun's account

    WAITFOR DELAY '00:00:10';

    -- Request Arun's account (AccountID = 1)

    UPDATE BankAccount
    SET Balance = Balance
    WHERE AccountID = 1;

    PRINT 'Session 2 locked Arun account.';

    COMMIT TRANSACTION;

    PRINT 'Session 2 committed successfully.';

END TRY

BEGIN CATCH

    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;

    PRINT 'Session 2 error: ' + ERROR_MESSAGE();

END CATCH;


-- ==============================
-- no deadlock script
-- ==============================


USE BankFundsTransfer;

BEGIN TRY

    BEGIN TRANSACTION;

    -- Always lock AccountID 1 first

    UPDATE BankAccount
    SET Balance = Balance
    WHERE AccountID = 1;

    PRINT 'Locked Account 1.';

    WAITFOR DELAY '00:00:05';

    -- Always lock AccountID 2 second

    UPDATE BankAccount
    SET Balance = Balance
    WHERE AccountID = 2;

    PRINT 'Locked Account 2.';

    COMMIT TRANSACTION;

    PRINT 'Transaction completed successfully.';

END TRY

BEGIN CATCH

    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;

    PRINT ERROR_MESSAGE();

END CATCH;

-- ===============
-- Task 5
-- ===============

SET STATISTICS IO ON;

SELECT
    AccountID,
    TransactionDate,
    TransactionType,
    Amount
FROM AccountStatement
WHERE AccountID = 1;

SET STATISTICS IO OFF;

-- covering index

CREATE NONCLUSTERED INDEX IX_AccountStatement_AccountID
ON AccountStatement(AccountID)
INCLUDE
(
    TransactionDate,
    TransactionType,
    Amount
);

