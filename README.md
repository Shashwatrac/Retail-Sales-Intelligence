# Retail Pulse — Myanmar Sales Intelligence

> A full-cycle data analytics project: structured SQL analysis + Power BI dashboards
> on 1,000+ retail transactions from three Myanmar branch stores (Q1 2019).

---

## What this project is about

Retail businesses often sit on mountains of transactional data without extracting meaningful signals from it. This project takes raw point-of-sale records from Branches A, B, and C across three Myanmar cities and turns them into clear, actionable intelligence — using SQL for deep exploration and Power BI for visual storytelling.

The result is a reproducible analytics pipeline covering product performance, customer behaviour, revenue trends, payment patterns, and branch-level comparisons.

---

## Dataset at a glance

| Attribute       | Detail                                  |
|----------------|-----------------------------------------|
| Rows            | 1,000 transactions                      |
| Time span       | January 2019 – March 2019               |
| Branches        | A → Yangon · B → Mandalay · C → Naypyitaw |
| Product lines   | 6 categories                            |
| Original fields | 17 columns                              |
| Derived columns | 4 (day shift, weekday, month, week no.) |

**Column inventory:** `invoice_id`, `branch`, `city`, `customer_type`, `gender`, `product_line`, `unit_price`, `quantity`, `vat`, `total`, `sale_date`, `sale_time`, `payment_method`, `cogs`, `gross_margin_pct`, `gross_income`, `rating`

---

## Project objectives

- Profile sales performance at branch, city, and product-line levels.
- Understand how customer demographics influence purchase patterns.
- Quantify revenue, COGS, gross income, and VAT distribution.
- Surface time-of-day and day-of-week patterns for operational planning.
- Rank products and branches using both absolute metrics and benchmarks.
- Present findings through interactive Power BI dashboards.

---

## Tech stack

| Layer          | Tools used                              |
|---------------|-----------------------------------------|
| Storage        | MySQL 8 (InnoDB)                        |
| Transformation | SQL — CTEs, window functions, subqueries|
| Visualisation  | Power BI Desktop, DAX                   |
| Data source    | CSV (Excel-compatible)                  |

---

## Repository structure

```
retail-pulse/
├── retail_pulse_analysis.sql   ← all SQL: schema, feature engineering, 35 queries
├── Amazon.csv                  ← raw transaction data
├── amazon_sales_report.pbix    ← Power BI report file
├── index.html                  ← project portfolio page
└── README.md
```

---

## Workflow

### 1 · Schema & data load
Created the `retail_pulse` database and a `transactions` table with appropriate data types and NOT NULL constraints. Loaded CSV data via MySQL import.

### 2 · Feature engineering
Added four derived columns directly on the table:

| Column        | Logic                                          |
|--------------|------------------------------------------------|
| `day_shift`   | Morning / Afternoon / Evening based on `HOUR(sale_time)` |
| `weekday_name`| `DAYNAME(sale_date)`                           |
| `month_label` | `MONTHNAME(sale_date)`                         |
| `week_no`     | `WEEK(sale_date)` for intra-month granularity  |

### 3 · Exploratory data analysis (SQL)
Structured into **7 analytical sections** with 35 total queries:

| Section | Focus area |
|---------|-----------|
| 1 | Geographic & branch overview |
| 2 | Product line performance |
| 3 | Revenue & cost analysis |
| 4 | Customer intelligence |
| 5 | Payment method insights |
| 6 | Time-based patterns |
| 7 | Advanced analytics (window functions, MoM growth, cumulative revenue) |

### 4 · Power BI dashboards
- Revenue by branch and city (bar + map visuals)
- Monthly COGS and income trend lines
- Product line breakdown (treemap + clustered bars)
- Customer type and gender slicers
- Payment method donut chart
- Rating distribution by product line

---

## Business questions answered (selected)

**Revenue & geography**
- Which city generates the highest total revenue?
- How does monthly revenue grow quarter-over-quarter?
- Which branch beats the average invoice benchmark?

**Product performance**
- Which product line tops revenue, unit volume, and VAT?
- How do product lines compare against the overall sales average?
- Which lines have above-average unit prices?

**Customer behaviour**
- Do Members out-spend Normal customers?
- Which gender buys which product lines most frequently?
- At which day shift do customers rate their experience highest?

**Operations**
- What is the peak sales shift per branch?
- Which weekday averages the best customer ratings?
- What does the cumulative daily revenue curve look like?

---

## Key findings

**Naypyitaw leads on revenue per transaction** — Branch C had fewer footfall but larger baskets, suggesting a higher-income customer profile or stronger upselling.

**Food & Beverages drives revenue; Fashion Accessories drives volume** — a classic price-volume tradeoff that should inform stock and margin strategy differently for each line.

**E-wallet is the preferred payment method** — accounting for the largest share of transactions, outpacing both Cash and Credit Card. Branch-level variation exists and is worth monitoring.

**Afternoon is the busiest shift, but Evening customers rate higher** — a signal that less-rushed Evening visits produce more satisfied shoppers, which has staffing and promotional implications.

**Members deliver higher lifetime value** — higher average spend and greater VAT contributions make loyalty membership a lever worth investing in.

**January was the strongest month for revenue; February saw peak COGS** — likely driven by post-New Year demand spikes and inventory restocking respectively.

---

## SQL highlights

```sql
-- Month-over-Month revenue change using LAG()
WITH monthly AS (
    SELECT month_label, MONTH(sale_date) AS month_num,
           ROUND(SUM(total), 2) AS revenue
    FROM transactions
    GROUP BY month_label, month_num
)
SELECT
    month_label,
    revenue,
    LAG(revenue) OVER (ORDER BY month_num)          AS prev_revenue,
    ROUND(revenue - LAG(revenue) OVER
         (ORDER BY month_num), 2)                   AS abs_change,
    ROUND((revenue - LAG(revenue) OVER
         (ORDER BY month_num))
         / LAG(revenue) OVER (ORDER BY month_num)
         * 100, 2)                                  AS pct_change
FROM monthly
ORDER BY month_num;
```

```sql
-- Top 3 highest-revenue invoices per branch using RANK()
WITH ranked_invoices AS (
    SELECT branch, invoice_id, total,
           RANK() OVER (PARTITION BY branch ORDER BY total DESC) AS rnk
    FROM transactions
)
SELECT branch, invoice_id, total
FROM ranked_invoices
WHERE rnk <= 3
ORDER BY branch, rnk;
```

---

## Future work

- [ ] Customer segmentation using RFM (Recency, Frequency, Monetary) scoring
- [ ] Python integration for predictive sales modelling
- [ ] Power BI Service deployment for live, shareable dashboards
- [ ] Cohort analysis tracking Members vs Normal customers over time
- [ ] Basket analysis — which product lines are bought together?

---

## Skills demonstrated

`SQL · Data Modelling · Window Functions · CTEs · Aggregation · Feature Engineering · Power BI · DAX · Data Storytelling · Business Intelligence`

---

*Data covers Q1 2019. Branch operations and city mappings reflect the dataset's source period.*