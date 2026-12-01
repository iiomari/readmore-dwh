-- ReadMore: queries to run and screenshot for the DWH exam (MySQL 8)
-- Run them in this order: the read-only queries first, the ones that change data (Part B) last.
USE readmore;

-- =====================================================================
-- PART A: read-only queries
-- =====================================================================

-- [Q10e] Total net sales per book category for each month of 2026
SELECT  d.Year,
        d.Month_Number,
        d.Month_Name,
        b.Category,
        SUM(f.Net_Sales_Amount) AS Total_Net_Sales
FROM    Fact_Sales f
JOIN    Dim_Date   d ON f.Order_Date_FK = d.Date_PK
JOIN    Dim_Book   b ON f.Book_FK       = b.Book_PK
WHERE   d.Year = 2026
GROUP BY d.Year, d.Month_Number, d.Month_Name, b.Category
ORDER BY d.Month_Number, b.Category;

-- [Q10b] Every foreign key of Fact_Sales and the dimension it points to
SELECT  COLUMN_NAME            AS Foreign_Key,
        REFERENCED_TABLE_NAME  AS Dimension_Table,
        REFERENCED_COLUMN_NAME AS Dimension_PK
FROM    information_schema.KEY_COLUMN_USAGE
WHERE   TABLE_SCHEMA = 'readmore'
AND     LOWER(TABLE_NAME) = 'fact_sales'
AND     REFERENCED_TABLE_NAME IS NOT NULL
ORDER BY ORDINAL_POSITION;

-- [Q10a] The grain: one row per order line (order O2 has two lines)
SELECT  Order_Number, Order_Line_Number, Book_FK, Quantity, Unit_Price,
        Gross_Amount, Discount_Amount, Net_Sales_Amount, Cost_Amount, Profit_Amount
FROM    Fact_Sales
ORDER BY Sales_PK;

-- [Q10c / Q7c] Degenerate dimension: Order_Number groups the lines of one order, no table needed
SELECT  Order_Number,
        COUNT(*)              AS Order_Lines,
        SUM(Net_Sales_Amount) AS Order_Net_Sales
FROM    Fact_Sales
GROUP BY Order_Number
ORDER BY Order_Number;

-- [Q10c / Q7d] Junk dimension: all 2 x 2 x 2 = 8 combinations of the three flags
SELECT * FROM Dim_Order_Profile;

-- [Q10c / Q7e] Role-playing dimension: Dim_Date joined twice (order date and delivery date)
SELECT  f.Order_Number,
        od.Full_Date AS Order_Date,
        dd.Full_Date AS Delivery_Date,
        dd.Month_Name AS Delivery_Month
FROM    Fact_Sales f
JOIN    Dim_Date od ON f.Order_Date_FK    = od.Date_PK
JOIN    Dim_Date dd ON f.Delivery_Date_FK = dd.Date_PK
ORDER BY f.Sales_PK;

-- [Q7b] Date key YYYYMMDD and the extra row for "no date"
SELECT * FROM Dim_Date WHERE Date_PK IN (20260410, 19000101);

-- [Q4d] Book hierarchy flattened into one dimension
SELECT Book_PK, Book_ID, Title, Subcategory, Category FROM Dim_Book;

-- [Q8b / Q10d] SCD Type 2 rows for customer C102 (history columns)
SELECT * FROM Dim_Customer WHERE Customer_ID = 'C102' ORDER BY Customer_PK;

-- [Q8d] ETL lookup: correct Customer_FK for a sale on 10 April 2026
SELECT  Customer_PK, City
FROM    Dim_Customer
WHERE   Customer_ID = 'C102'
AND     DATE '2026-04-10' BETWEEN Ef_Date AND Ex_Date;

-- [Q10d] Sales by customer city: old sales stay in Cairo, new sales go to Alexandria
SELECT  c.City, SUM(f.Net_Sales_Amount) AS Net_Sales
FROM    Fact_Sales f
JOIN    Dim_Customer c ON f.Customer_FK = c.Customer_PK
GROUP BY c.City
ORDER BY c.City;

-- [Q6b] Ratio done right: SUM(profit) / SUM(net sales), compared with the wrong average of line ratios
SELECT  b.Category,
        SUM(f.Net_Sales_Amount) AS Net_Sales,
        SUM(f.Profit_Amount)    AS Profit,
        ROUND(100 * SUM(f.Profit_Amount) / SUM(f.Net_Sales_Amount), 1) AS Correct_Margin_Pct,
        ROUND(100 * AVG(f.Profit_Amount / f.Net_Sales_Amount), 1)       AS Wrong_Avg_Margin_Pct
FROM    Fact_Sales f
JOIN    Dim_Book b ON f.Book_FK = b.Book_PK
GROUP BY b.Category
ORDER BY b.Category;

-- [Q6c] Year-to-date calculated in the query, not stored in the fact table
SELECT  d.Month_Number,
        d.Month_Name,
        SUM(f.Net_Sales_Amount) AS Month_Sales,
        SUM(SUM(f.Net_Sales_Amount)) OVER (ORDER BY d.Month_Number) AS YTD_Sales
FROM    Fact_Sales f
JOIN    Dim_Date d ON f.Order_Date_FK = d.Date_PK
WHERE   d.Year = 2026
GROUP BY d.Month_Number, d.Month_Name
ORDER BY d.Month_Number;

-- [Q9c] Why dimensions load first: a fact row whose customer does not exist yet is rejected
-- (expected: Error 1452, foreign key constraint fails; screenshot the error message)
INSERT INTO Fact_Sales (Order_Date_FK, Delivery_Date_FK, Customer_FK, Book_FK, Branch_FK, Payment_Method_FK,
                        Order_Profile_FK, Order_Number, Order_Line_Number, Quantity, Unit_Price,
                        Gross_Amount, Discount_Amount, Net_Sales_Amount, Cost_Amount, Profit_Amount)
VALUES (20260501, 19000101, 999, 1, 1, 1, 5, 'O5', 1, 1, 100, 100, 0, 100, 60, 40);

-- =====================================================================
-- PART B: queries that change data (run last)
-- =====================================================================

-- Workbench blocks UPDATE when the WHERE does not use a key column (Error 1175); turn that off for this session
SET SQL_SAFE_UPDATES = 0;

-- [Q8b / Q10d] Apply SCD Type 2: Sara moves to Giza on 2026-09-01
UPDATE Dim_Customer
SET    Ex_Date = DATE '2026-08-31', Is_Current = 'No'
WHERE  Customer_ID = 'C102' AND Is_Current = 'Yes';

INSERT INTO Dim_Customer (Customer_ID, Customer_Name, City, Ef_Date, Ex_Date, Is_Current)
VALUES ('C102', 'Sara Ali', 'Giza', '2026-09-01', '2100-01-01', 'Yes');

SELECT * FROM Dim_Customer WHERE Customer_ID = 'C102' ORDER BY Customer_PK;

-- [Q8a / Q10d] Apply SCD Type 1: correct a book title (one row changes, Book_PK stays)
SELECT Book_PK, Book_ID, Title FROM Dim_Book WHERE Book_ID = '978-2';   -- before

UPDATE Dim_Book
SET    Title = 'The 5AM Club'
WHERE  Book_ID = '978-2';

SELECT Book_PK, Book_ID, Title FROM Dim_Book WHERE Book_ID = '978-2';   -- after
