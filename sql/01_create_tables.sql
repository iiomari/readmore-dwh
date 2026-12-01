-- ReadMore bookstore: sales star schema (MySQL 8)
-- Grain of Fact_Sales: one order line (one book in one order)

CREATE DATABASE IF NOT EXISTS readmore;
USE readmore;

CREATE TABLE Dim_Date (
    Date_PK        INT PRIMARY KEY,          -- YYYYMMDD, 19000101 = no date
    Full_Date      DATE NOT NULL,
    Day_Of_Month   TINYINT,
    Month_Number   TINYINT,
    Month_Name     VARCHAR(10),
    Quarter        VARCHAR(7),               -- e.g. 2026-Q1
    Year           SMALLINT,
    Weekday_Name   VARCHAR(10),
    Is_Weekend     BOOLEAN
);

CREATE TABLE Dim_Book (
    Book_PK        INT AUTO_INCREMENT PRIMARY KEY,
    Book_ID        VARCHAR(20) NOT NULL,     -- natural key (ISBN)
    Title          VARCHAR(300),             -- SCD Type 1 (overwrite corrections)
    Author         VARCHAR(150),
    Publisher      VARCHAR(150),
    Subcategory    VARCHAR(100),             -- hierarchy flattened
    Category       VARCHAR(100)
);

CREATE TABLE Dim_Customer (
    Customer_PK    INT AUTO_INCREMENT PRIMARY KEY,
    Customer_ID    VARCHAR(20) NOT NULL,     -- natural key
    Customer_Name  VARCHAR(150),
    City           VARCHAR(100),             -- SCD Type 2
    Ef_Date        DATE NOT NULL,
    Ex_Date        DATE NOT NULL DEFAULT '2100-01-01',
    Is_Current     VARCHAR(3) NOT NULL DEFAULT 'Yes'
);

CREATE TABLE Dim_Branch (
    Branch_PK      INT AUTO_INCREMENT PRIMARY KEY,
    Branch_ID      VARCHAR(10) NOT NULL,     -- natural key; 'WEB' = website
    Branch_Name    VARCHAR(100),
    Branch_Type    VARCHAR(20),              -- Physical store / Website
    City           VARCHAR(100)              -- 'Online' for the website
);

CREATE TABLE Dim_Payment_Method (
    Payment_Method_PK   INT AUTO_INCREMENT PRIMARY KEY,
    Payment_Method_Name VARCHAR(50)           -- Cash, Card, Bank transfer, ...
);

-- Junk dimension: every combination of the three order flags (2 x 2 x 2 = 8 rows)
CREATE TABLE Dim_Order_Profile (
    Order_Profile_PK  INT AUTO_INCREMENT PRIMARY KEY,
    Is_Gift_Wrapped   CHAR(1)     NOT NULL,   -- Y / N
    Order_Channel     VARCHAR(10) NOT NULL,   -- In-store / Online
    Payment_Status    VARCHAR(10) NOT NULL    -- Paid / Pending
);

CREATE TABLE Fact_Sales (
    Sales_PK           BIGINT AUTO_INCREMENT PRIMARY KEY,
    Order_Date_FK      INT NOT NULL,
    Delivery_Date_FK   INT NOT NULL,          -- 19000101 for in-store orders
    Customer_FK        INT NOT NULL,
    Book_FK            INT NOT NULL,
    Branch_FK          INT NOT NULL,
    Payment_Method_FK  INT NOT NULL,
    Order_Profile_FK   INT NOT NULL,
    Order_Number       VARCHAR(20) NOT NULL,  -- degenerate dimension
    Order_Line_Number  SMALLINT    NOT NULL,
    Quantity           INT           NOT NULL,
    Unit_Price         DECIMAL(10,2) NOT NULL, -- non-additive, kept for reference
    Gross_Amount       DECIMAL(12,2) NOT NULL, -- Quantity * Unit_Price
    Discount_Amount    DECIMAL(12,2) NOT NULL DEFAULT 0,
    Net_Sales_Amount   DECIMAL(12,2) NOT NULL, -- Gross_Amount - Discount_Amount
    Cost_Amount        DECIMAL(12,2) NOT NULL, -- cost of the whole line
    Profit_Amount      DECIMAL(12,2) NOT NULL, -- Net_Sales_Amount - Cost_Amount
    FOREIGN KEY (Order_Date_FK)     REFERENCES Dim_Date(Date_PK),
    FOREIGN KEY (Delivery_Date_FK)  REFERENCES Dim_Date(Date_PK),
    FOREIGN KEY (Customer_FK)       REFERENCES Dim_Customer(Customer_PK),
    FOREIGN KEY (Book_FK)           REFERENCES Dim_Book(Book_PK),
    FOREIGN KEY (Branch_FK)         REFERENCES Dim_Branch(Branch_PK),
    FOREIGN KEY (Payment_Method_FK) REFERENCES Dim_Payment_Method(Payment_Method_PK),
    FOREIGN KEY (Order_Profile_FK)  REFERENCES Dim_Order_Profile(Order_Profile_PK)
);
