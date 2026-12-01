-- ReadMore: sample data for testing the star schema (MySQL 8, run AFTER 01_create_tables.sql)
-- Order: dimensions first, then the fact table (FKs need the dimension rows).
USE readmore;

-- Dim_Date: every day from 2025-12-01 to 2026-12-31 + one "no date" row
INSERT INTO Dim_Date
WITH RECURSIVE days AS (
    SELECT DATE '2025-12-01' AS d
    UNION ALL
    SELECT d + INTERVAL 1 DAY FROM days WHERE d < DATE '2026-12-31'
)
SELECT CAST(DATE_FORMAT(d, '%Y%m%d') AS UNSIGNED),   -- Date_PK = YYYYMMDD
       d,
       DAY(d),
       MONTH(d),
       MONTHNAME(d),
       CONCAT(YEAR(d), '-Q', QUARTER(d)),
       YEAR(d),
       DAYNAME(d),
       DAYOFWEEK(d) IN (6, 7)                        -- Friday/Saturday weekend
FROM days;

INSERT INTO Dim_Date VALUES (19000101, '1900-01-01', 1, 1, 'Unknown', 'Unknown', 1900, 'Unknown', FALSE);

-- Dim_Book (hierarchy flattened)
INSERT INTO Dim_Book (Book_ID, Title, Author, Publisher, Subcategory, Category) VALUES
 ('978-1', 'The Data Warehouse Toolkit', 'Ralph Kimball', 'Wiley',         'Databases',            'Technology'),
 ('978-2', 'The 5 AM Club',              'Robin Sharma',  'HarperCollins', 'Personal development', 'Self-help'),
 ('978-3', 'Atomic Habits',              'James Clear',   'Avery',         'Productivity',         'Self-help');

-- Dim_Customer (SCD Type 2: Sara moved from Cairo to Alexandria on 2026-03-01)
INSERT INTO Dim_Customer (Customer_ID, Customer_Name, City, Ef_Date, Ex_Date, Is_Current) VALUES
 ('C102', 'Sara Ali', 'Cairo',      '2024-01-01', '2026-02-28', 'No'),    -- Customer_PK 1
 ('C102', 'Sara Ali', 'Alexandria', '2026-03-01', '2100-01-01', 'Yes');   -- Customer_PK 2

-- Dim_Branch (the website is one row, so the FK is never NULL)
INSERT INTO Dim_Branch (Branch_ID, Branch_Name, Branch_Type, City) VALUES
 ('B01', 'Olaya',   'Physical store', 'Riyadh'),   -- Branch_PK 1
 ('WEB', 'Website', 'Website',        'Online');   -- Branch_PK 2

INSERT INTO Dim_Payment_Method (Payment_Method_Name) VALUES ('Cash'), ('Card');

-- Junk dimension: all 2 x 2 x 2 = 8 combinations
-- 1 Y/In-store/Paid  2 Y/In-store/Pending  3 Y/Online/Paid  4 Y/Online/Pending
-- 5 N/In-store/Paid  6 N/In-store/Pending  7 N/Online/Paid  8 N/Online/Pending
INSERT INTO Dim_Order_Profile (Is_Gift_Wrapped, Order_Channel, Payment_Status)
SELECT g, c, p
FROM (SELECT 'Y' AS g UNION ALL SELECT 'N') AS a
CROSS JOIN (SELECT 'In-store' AS c UNION ALL SELECT 'Online') AS b
CROSS JOIN (SELECT 'Paid' AS p UNION ALL SELECT 'Pending') AS x
ORDER BY g DESC, c, p;

-- Fact_Sales: one row per order line
-- O1 is in December 2025, so the 2026 query must NOT include it.
INSERT INTO Fact_Sales (Order_Date_FK, Delivery_Date_FK, Customer_FK, Book_FK, Branch_FK, Payment_Method_FK,
                        Order_Profile_FK, Order_Number, Order_Line_Number, Quantity, Unit_Price,
                        Gross_Amount, Discount_Amount, Net_Sales_Amount, Cost_Amount, Profit_Amount) VALUES
 (20251215, 19000101, 1, 1, 1, 1, 5, 'O1', 1, 1, 100, 100,  0, 100,  60, 40),
 (20260110, 19000101, 1, 1, 1, 1, 5, 'O2', 1, 2, 100, 200, 20, 180, 120, 60),
 (20260110, 19000101, 1, 3, 1, 1, 5, 'O2', 2, 1,  50,  50,  0,  50,  30, 20),
 (20260115, 20260118, 1, 2, 2, 2, 7, 'O3', 1, 1,  40,  40,  5,  35,  20, 15),
 (20260410, 20260412, 2, 3, 2, 2, 7, 'O4', 1, 3,  50, 150, 10, 140,  90, 50);
