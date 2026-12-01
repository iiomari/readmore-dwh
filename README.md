# ReadMore Sales Star Schema (MySQL)

Implementation of the Q10 case study from the DWH Concepts & Dimensional Modeling exam.
ReadMore is a bookstore chain with 5 branches and one website. I built the star schema in MySQL, loaded sample data and ran the Q10e query on it.

## Grain

One row in `Fact_Sales` = one order line (one book in one order).

## Tables

| Table | Type | Notes |
|---|---|---|
| Fact_Sales | Fact | Quantity, gross, discount, net sales, cost, profit |
| Dim_Date | Dimension | Key is YYYYMMDD. Used twice: order date and delivery date (role-playing). Row 19000101 = no date |
| Dim_Customer | Dimension | City is SCD Type 2 (Ef_Date, Ex_Date, Is_Current) |
| Dim_Book | Dimension | Category and subcategory are flattened into the table. Title is SCD Type 1 |
| Dim_Branch | Dimension | 5 stores + one row for the website |
| Dim_Payment_Method | Dimension | Cash, card |
| Dim_Order_Profile | Junk dimension | Is_Gift_Wrapped, Order_Channel, Payment_Status (8 rows) |

`Order_Number` stays in the fact table as a degenerate dimension.

## ERD

![ERD](images/erd.png)

## How to run

Run the files in MySQL 8 (MySQL Workbench) in this order:

1. `sql/01_create_tables.sql` creates the `readmore` database and the 7 tables
2. `sql/02_sample_data.sql` loads the dimensions first, then the facts
3. `sql/03_q10e_net_sales_by_category_month.sql` runs the Q10e query
4. `sql/04_check_queries.sql` has extra queries I used to check the model (SCD lookup, margin, YTD, FK error)

## Q10e result

Total net sales per book category for each month of 2026. The December 2025 order is not included.

![Q10e result](images/q10e_result.png)
