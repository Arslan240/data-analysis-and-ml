-- KPI test (important)
-- Each KPI must answer:
-- “If this number changes, what would a business DO?”

/*
    1. KPI - Monthly Revenue (trend + % change)
    2. Monthly Active Customers
    3. -- 3rd KPI - Repeat Customer Rate = proportion of customers with more than one purchase
Retention / health
    4. % customers ordering again within 60 days
    5. Churn proxy (no order in last N days)
Stability metrics
    6. Revenue volatility (rolling std)
    7. Customer concentration (top 10% revenue share)
*/

-- 1st KPI - Monthly Revenue (trend + % change)
WITH CTE_Mon_Revenue AS (
    SELECT 
        strftime('%Y-%m',InvoiceDate) AS Month,
         SUM(TotalAmount) AS CurrentRevenue
    FROM retail2
    GROUP BY strftime('%Y-%m',InvoiceDate) 
),
CTE_Prev_Revenue AS (
    SELECT 
        *,
        LAG(CurrentRevenue,1,0) OVER(ORDER BY Month) PrevRevenue
FROM CTE_Mon_Revenue
)
SELECT 
    *,
        CASE 
            WHEN PrevRevenue == 0 THEN 0
            ELSE ROUND((CurrentRevenue - PrevRevenue) / PrevRevenue * 100, 2)
        END AS MoM_Change
FROM CTE_Prev_Revenue

-- 2nd KPI - Monthly Active Customers
SELECT 
    strftime('%Y-%m',InvoiceDate) AS Month,
    COUNT(DISTINCT(`Customer ID`)) AS MonthlyCustomers
FROM retail2
WHERE `Customer ID` IS NOT NULL AND `Customer ID` != ''
GROUP BY strftime('%Y-%m',InvoiceDate)


-- 3rd KPI - Repeat Customer Rate = proportion of customers with more than one purchase
-- Issues
-- 1. I had a negative OrderGap in the output, then I realised I was not using PARTITION BY Customer ID.
-- 2. GROUP BY runs after LAG, GROUP BY is necessary to run first cause we need one row per customer per invoice.
-- 3. So, we'll do GROUP BY first, LAG second and OrderGap calculation in 3rd.
-- We'll create a view to reuse this logic.
CREATE VIEW V_Order_Gap AS 
WITH CTE_Grouping AS (
    SELECT
        `Customer ID`,
        Invoice,
        MIN(InvoiceDate) AS InvoiceDate
    FROM retail2
    WHERE `Customer ID` IS NOT NULL AND `Customer ID` != ''
    GROUP BY `Customer ID`, Invoice
),
CTE_PrevDate AS (
    SELECT 
        `Customer ID`,
        Invoice,
        DATE(InvoiceDate) AS CurrDate,
        LAG(DATE(InvoiceDate)) OVER(PARTITION BY `Customer ID` ORDER BY DATE(InvoiceDate)) PrevDate
    FROM CTE_Grouping
)
SELECT
    *,
    CASE
        WHEN PrevDate IS NULL THEN 0
        ELSE julianday(CurrDate) - julianday(PrevDate)
    END AS OrderGap
FROM CTE_PrevDate

SELECT * FROM V_Order_Gap


-- THIS IS ACTUAL QUERY ABOVE WAS NOT THE RIGHT ONE FOR THIS KPI - one row per order
WITH CTE_Grouping AS (    
    SELECT
        `Customer ID`,
        Invoice,
        MIN(InvoiceDate) AS InvoiceDate
    FROM retail2
    WHERE `Customer ID` IS NOT NULL AND `Customer ID` != ''
    GROUP BY `Customer ID`, Invoice
),
CTE_OrderCount AS(
    SELECT 
        `Customer ID`,
        COUNT(Invoice) AS Orders
    FROM CTE_Grouping
    GROUP BY `Customer ID`
    ORDER BY COUNT(Invoice)
)
SELECT
    CASE
        WHEN Orders == 1 THEN 'OneTime'
        ELSE 'Return'
    END AS Class,
    COUNT(`Customer ID`) AS Customers
FROM CTE_OrderCount
GROUP BY
    CASE
        WHEN Orders == 1 THEN 'OneTime'
        ELSE 'Return'
    END 
    
-- Using above query we can calculate the proportion in pandas easily

-- Note: It is also possible to extend this logic to a time-based KPI by tracking 
-- repeat vs one-time customers per month. 
-- In that case, a customer is considered "Return" in a given month if they have 
-- placed more than one order up to that month, and "OneTime" otherwise. 
-- This allows monitoring repeat customer behaviour over time, though it requires 
-- cumulative aggregation per customer and month. 
-- For the purposes of this analysis, we are only computing the overall repeat customer rate.
-- First Assign month to each order of a customer, then cumulatively add number of orders for that customer in following months
-- This way you track the behavior of the customer through time and it can be showed by charts in reports.

------------------------------------------------------------------------------------------------------------------------
-- KPI 4: % customers ordering again within 60 days
-- To calculate correctly, we take one row per customer order and find order gap
-- Unsuccessfull
--SELECT 
--    `Customer ID`,
--    CASE
--        WHEN OrderGap BETWEEN 1 AND 60 THEN 1
--        WHEN OrderGap > 60 THEN 0
--        WHEN OrderGap  > 0 THEN 0 -- mean customer reordered within 60 days
--        ELSE 0
--    END AS Reorder60
--FROM V_Order_Gap
--GROUP BY `Customer ID`
--HAVING Reorder60 = 0

-- find order gap but not from prev order, find cumulative order gap starting from their first order, -- use less
-- just take simple order gap logic, then if the order gap is less than 60, 
-- then we'll use case in select statement and group by that same case statement
-- and use a COUNT(*) aggregate function to find out how many are ordering withing 60 days

-- This one is done as well, now  we can easily calculate proportion in pandas as well
-- This code calculates - What proportion of order events have a next order within 60 days?
SELECT 
     CASE
         WHEN OrderGap <= 60 THEN 'Return60'
         ELSE 'Others'
     END AS Classes,
     COUNT(*) AS Count
FROM V_Order_Gap
GROUP BY 
    CASE
         WHEN OrderGap <= 60 THEN 'Return60'
         ELSE 'Others'
     END
     
     
-- KPI 5: Churn proxy (no order in last N days)
-- We find all unique customers
-- left join them on recent orders
-- and then count the recent orders for that customer, if its 0 then we assign them high risk,medium and low accordingly


-- our ref date = 2011-12-09, last date of the dataset, realistically it should be today if working on live data.
SELECT 
    MAX(DATE(InvoiceDate))
FROM retail2

WITH AllCustomers AS (
    SELECT DISTINCT `Customer ID`
    FROM retail2
    WHERE `Customer ID` IS NOT NULL AND `Customer ID` != ''
),
RecentOrders AS (
    SELECT 
        `Customer ID`,
        Invoice
    FROM retail2
    WHERE InvoiceDate >= DATE('2011-12-09','-60 days')
    GROUP BY `Customer ID`, Invoice
)
SELECT
    c.`Customer ID`,
   CASE
        WHEN COUNT(r.Invoice) = 0 THEN 'High'
        WHEN COUNT(r.Invoice) BETWEEN 1 AND 2 THEN 'Medium'
        ELSE 'Low'
    END AS ChurnRisk,
    COUNT(r.Invoice) AS OrdersLast60
FROM AllCustomers c
LEFT JOIN RecentOrders r
    ON c.`Customer ID` = r.`Customer ID`
GROUP BY c.`Customer ID`;


-- KPI 6: Weekly total revenue
-- this is necessary to see how the revenue is changing over time. We can calculate percentage change as well
SELECT
    strftime('%Y-%W',InvoiceDate) AS Week,
    ROUND(SUM(TotalAmount),2) AS Revenue
 FROM retail2
 WHERE `Customer ID` IS NOT NULL AND `Customer ID` != ''
 GROUP BY strftime('%Y-%W', InvoiceDate)
 ORDER BY strftime('%Y-%W',InvoiceDate)
    

