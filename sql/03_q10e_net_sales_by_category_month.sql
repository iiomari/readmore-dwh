USE readmore;
-- Q10e: total net sales per book category for each month of 2026 (by order date)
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
