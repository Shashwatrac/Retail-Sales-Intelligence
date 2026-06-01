-- ============================================================
--   RETAIL PULSE: Myanmar Branch Sales Intelligence
--   Tool     : MySQL
--   Dataset  : 1,000+ retail transactions (Jan–Mar 2019)
--   Branches : A (Yangon) | B (Mandalay) | C (Naypyitaw)
-- ============================================================

CREATE DATABASE IF NOT EXISTS retail_pulse;
USE retail_pulse;

-- ─────────────────────────────────────────────
--  TABLE DEFINITION
-- ─────────────────────────────────────────────
CREATE TABLE transactions (
    invoice_id           VARCHAR(30)     NOT NULL PRIMARY KEY,
    branch               VARCHAR(5)      NOT NULL,
    city                 VARCHAR(30)     NOT NULL,
    customer_type        VARCHAR(30)     NOT NULL,   -- 'Member' or 'Normal'
    gender               VARCHAR(10)     NOT NULL,
    product_line         VARCHAR(100)    NOT NULL,
    unit_price           DECIMAL(10,2)   NOT NULL,
    quantity             INT             NOT NULL,
    vat                  FLOAT(6,4)      NOT NULL,
    total                DECIMAL(10,2)   NOT NULL,
    sale_date            DATE            NOT NULL,
    sale_time            TIME            NOT NULL,
    payment_method       VARCHAR(30)     NOT NULL,
    cogs                 DECIMAL(10,2)   NOT NULL,
    gross_margin_pct     FLOAT(11,9)     NOT NULL,
    gross_income         DECIMAL(10,2)   NOT NULL,
    rating               FLOAT(2,1)      NOT NULL
);

-- ─────────────────────────────────────────────
--  FEATURE ENGINEERING  –  Derived Columns
-- ─────────────────────────────────────────────

-- 1. Shift of day based on hour
ALTER TABLE transactions ADD COLUMN day_shift VARCHAR(15);

SET SQL_SAFE_UPDATES = 0;
UPDATE transactions
SET day_shift = CASE
    WHEN HOUR(sale_time) BETWEEN 0  AND 11 THEN 'Morning'
    WHEN HOUR(sale_time) BETWEEN 12 AND 17 THEN 'Afternoon'
    ELSE 'Evening'
END;

-- 2. Weekday name
ALTER TABLE transactions ADD COLUMN weekday_name VARCHAR(15);
UPDATE transactions SET weekday_name = DAYNAME(sale_date);

-- 3. Calendar month name
ALTER TABLE transactions ADD COLUMN month_label VARCHAR(15);
UPDATE transactions SET month_label = MONTHNAME(sale_date);

-- 4. Week number within year
ALTER TABLE transactions ADD COLUMN week_no TINYINT;
UPDATE transactions SET week_no = WEEK(sale_date);


-- ============================================================
--  SECTION 1 : GEOGRAPHIC & BRANCH OVERVIEW
-- ============================================================

-- Q1. How many distinct cities are represented?
SELECT
    city,
    COUNT(*) AS total_transactions
FROM transactions
GROUP BY city
ORDER BY total_transactions DESC;

-- Q2. Branch–City mapping
SELECT DISTINCT branch, city
FROM transactions
ORDER BY branch;

-- Q3. Transaction share (%) per city
SELECT
    city,
    COUNT(*)                                         AS txn_count,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(), 2) AS txn_share_pct
FROM transactions
GROUP BY city;


-- ============================================================
--  SECTION 2 : PRODUCT LINE PERFORMANCE
-- ============================================================

-- Q4. Distinct product lines and their transaction count
SELECT
    product_line,
    COUNT(*) AS txn_count
FROM transactions
GROUP BY product_line
ORDER BY txn_count DESC;

-- Q5. Product line with highest units sold
SELECT
    product_line,
    SUM(quantity) AS total_units_sold
FROM transactions
GROUP BY product_line
ORDER BY total_units_sold DESC;

-- Q6. Product line that generated the highest revenue
SELECT
    product_line,
    ROUND(SUM(total), 2) AS total_revenue
FROM transactions
GROUP BY product_line
ORDER BY total_revenue DESC
LIMIT 1;

-- Q7. Product line with highest cumulative VAT burden
SELECT
    product_line,
    ROUND(SUM(vat), 2) AS total_vat
FROM transactions
GROUP BY product_line
ORDER BY total_vat DESC
LIMIT 1;

-- Q8. Revenue ranking of all product lines using window function
SELECT
    product_line,
    ROUND(SUM(total), 2)                       AS revenue,
    RANK() OVER (ORDER BY SUM(total) DESC)     AS revenue_rank
FROM transactions
GROUP BY product_line;

-- Q9. Sales quality tag per product line (above / below overall average)
WITH avg_cte AS (
    SELECT AVG(total) AS overall_avg FROM transactions
)
SELECT
    t.product_line,
    ROUND(SUM(t.total), 2)                                     AS revenue,
    ROUND(a.overall_avg, 2)                                    AS benchmark,
    IF(SUM(t.total) > a.overall_avg, 'Above Average', 'Below Average') AS performance_tag
FROM transactions t
CROSS JOIN avg_cte a
GROUP BY t.product_line, a.overall_avg
ORDER BY revenue DESC;

-- Q10. Average customer rating per product line
SELECT
    product_line,
    ROUND(AVG(rating), 2) AS avg_rating
FROM transactions
GROUP BY product_line
ORDER BY avg_rating DESC;


-- ============================================================
--  SECTION 3 : REVENUE & COST ANALYSIS
-- ============================================================

-- Q11. Monthly revenue summary
SELECT
    month_label,
    ROUND(SUM(total), 2) AS monthly_revenue,
    COUNT(*)             AS transactions
FROM transactions
GROUP BY month_label
ORDER BY FIELD(month_label, 'January', 'February', 'March');

-- Q12. Month with peak cost of goods sold
SELECT
    month_label,
    ROUND(MAX(cogs), 2) AS peak_cogs
FROM transactions
GROUP BY month_label
ORDER BY peak_cogs DESC
LIMIT 1;

-- Q13. City with highest total revenue
SELECT
    city,
    ROUND(SUM(total), 2) AS city_revenue
FROM transactions
GROUP BY city
ORDER BY city_revenue DESC
LIMIT 1;

-- Q14. City with highest effective VAT rate
SELECT
    city,
    ROUND((SUM(vat) / SUM(total)) * 100, 4) AS effective_vat_pct
FROM transactions
GROUP BY city
ORDER BY effective_vat_pct DESC
LIMIT 1;

-- Q15. Gross income by branch
SELECT
    branch,
    ROUND(SUM(gross_income), 2) AS total_gross_income
FROM transactions
GROUP BY branch
ORDER BY total_gross_income DESC;

-- Q16. Branches that beat the average invoice value
SET @overall_avg = (SELECT AVG(total) FROM transactions);
SELECT
    branch,
    ROUND(SUM(total), 2)  AS branch_revenue,
    ROUND(@overall_avg, 2) AS avg_benchmark
FROM transactions
GROUP BY branch
HAVING branch_revenue > @overall_avg;


-- ============================================================
--  SECTION 4 : CUSTOMER INTELLIGENCE
-- ============================================================

-- Q17. Count of distinct customer types
SELECT
    customer_type,
    COUNT(*) AS frequency
FROM transactions
GROUP BY customer_type
ORDER BY frequency DESC;

-- Q18. Customer type driving highest revenue
SELECT
    customer_type,
    ROUND(SUM(total), 2) AS total_spent
FROM transactions
GROUP BY customer_type
ORDER BY total_spent DESC
LIMIT 1;

-- Q19. Customer type with highest VAT contributions
SELECT
    customer_type,
    ROUND(SUM(vat), 2) AS vat_paid
FROM transactions
GROUP BY customer_type
ORDER BY vat_paid DESC
LIMIT 1;

-- Q20. Dominant gender overall
SELECT
    gender,
    COUNT(*) AS count
FROM transactions
GROUP BY gender
ORDER BY count DESC
LIMIT 1;

-- Q21. Gender distribution within each branch
SELECT
    branch,
    gender,
    COUNT(*) AS count
FROM transactions
GROUP BY branch, gender
ORDER BY branch, count DESC;

-- Q22. Most purchased product line by each gender
WITH ranked AS (
    SELECT
        gender,
        product_line,
        COUNT(*) AS purchase_count,
        RANK() OVER (PARTITION BY gender ORDER BY COUNT(*) DESC) AS rnk
    FROM transactions
    GROUP BY gender, product_line
)
SELECT gender, product_line, purchase_count
FROM ranked
WHERE rnk = 1;


-- ============================================================
--  SECTION 5 : PAYMENT METHOD INSIGHTS
-- ============================================================

-- Q23. Distinct payment methods and usage count
SELECT
    payment_method,
    COUNT(*) AS usage_count
FROM transactions
GROUP BY payment_method
ORDER BY usage_count DESC;

-- Q24. Most frequently used payment method
SELECT
    payment_method,
    COUNT(*) AS usage_count
FROM transactions
GROUP BY payment_method
ORDER BY usage_count DESC
LIMIT 1;

-- Q25. Payment method preference by city
SELECT
    city,
    payment_method,
    COUNT(*) AS frequency
FROM transactions
GROUP BY city, payment_method
ORDER BY city, frequency DESC;


-- ============================================================
--  SECTION 6 : TIME-BASED PATTERNS
-- ============================================================

-- Q26. Sales volume by shift (Morning / Afternoon / Evening)
SELECT
    day_shift,
    COUNT(*)             AS transactions,
    ROUND(SUM(total), 2) AS revenue
FROM transactions
GROUP BY day_shift
ORDER BY revenue DESC;

-- Q27. Peak sales shift by branch
SELECT
    branch,
    day_shift,
    COUNT(*) AS txn_count
FROM transactions
GROUP BY branch, day_shift
ORDER BY branch, txn_count DESC;

-- Q28. Day of week with highest average rating
SELECT
    weekday_name,
    ROUND(AVG(rating), 3) AS avg_rating
FROM transactions
GROUP BY weekday_name
ORDER BY avg_rating DESC
LIMIT 1;

-- Q29. Average rating by shift and branch
SELECT
    branch,
    day_shift,
    ROUND(AVG(rating), 2) AS avg_rating,
    ROUND(MAX(rating), 1) AS best_rating
FROM transactions
GROUP BY branch, day_shift
ORDER BY branch, avg_rating DESC;

-- Q30. Best weekday per branch (by average rating) – Window Function
WITH branch_day AS (
    SELECT
        branch,
        weekday_name,
        ROUND(AVG(rating), 2)                                          AS avg_rating,
        RANK() OVER (PARTITION BY branch ORDER BY AVG(rating) DESC)    AS rnk
    FROM transactions
    GROUP BY branch, weekday_name
)
SELECT branch, weekday_name, avg_rating
FROM branch_day
WHERE rnk = 1
ORDER BY branch;


-- ============================================================
--  SECTION 7 : ADVANCED / BONUS ANALYTICS
-- ============================================================

-- Q31. Running revenue total by date (daily cumulative)
SELECT
    sale_date,
    ROUND(SUM(total), 2)                                    AS daily_revenue,
    ROUND(SUM(SUM(total)) OVER (ORDER BY sale_date), 2)    AS cumulative_revenue
FROM transactions
GROUP BY sale_date
ORDER BY sale_date;

-- Q32. Top 3 highest-revenue invoices per branch
WITH ranked_invoices AS (
    SELECT
        branch,
        invoice_id,
        total,
        RANK() OVER (PARTITION BY branch ORDER BY total DESC) AS rnk
    FROM transactions
)
SELECT branch, invoice_id, total
FROM ranked_invoices
WHERE rnk <= 3
ORDER BY branch, rnk;

-- Q33. Month-over-Month revenue change
WITH monthly AS (
    SELECT
        month_label,
        MONTH(sale_date)         AS month_num,
        ROUND(SUM(total), 2)     AS revenue
    FROM transactions
    GROUP BY month_label, month_num
)
SELECT
    month_label,
    revenue,
    LAG(revenue) OVER (ORDER BY month_num)                                   AS prev_revenue,
    ROUND(revenue - LAG(revenue) OVER (ORDER BY month_num), 2)               AS abs_change,
    ROUND(
        (revenue - LAG(revenue) OVER (ORDER BY month_num))
        / LAG(revenue) OVER (ORDER BY month_num) * 100,
    2)                                                                        AS pct_change
FROM monthly
ORDER BY month_num;

-- Q34. Product lines with above-average unit price
SELECT
    product_line,
    ROUND(AVG(unit_price), 2)  AS avg_unit_price
FROM transactions
GROUP BY product_line
HAVING avg_unit_price > (SELECT AVG(unit_price) FROM transactions)
ORDER BY avg_unit_price DESC;

-- Q35. Correlation proxy: avg quantity vs avg rating per product line
SELECT
    product_line,
    ROUND(AVG(quantity), 2) AS avg_qty,
    ROUND(AVG(rating),   2) AS avg_rating
FROM transactions
GROUP BY product_line
ORDER BY avg_rating DESC;