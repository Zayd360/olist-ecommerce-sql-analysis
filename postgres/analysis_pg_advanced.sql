-- ============================================================================
-- Olist Brazilian E-Commerce — Advanced PostgreSQL analysis (Q11–Q15)
-- These queries exist ONLY in the PostgreSQL version. They use the features
-- SQLite makes painful or impossible to show well: LAG/LEAD, moving
-- averages, PERCENTILE_CONT, NTILE, and a full cohort/retention analysis.
-- Revenue convention is unchanged: SUM(payments.payment_value) for DELIVERED
-- orders only.
-- Run:  psql -U postgres -d olist -f postgres/analysis_pg_advanced.sql
-- ============================================================================

-- Q11. Monthly growth: MoM change, running total, 3-month moving average ------
-- Question: Is revenue actually growing month to month, or just drifting up?
-- Skills: LAG() for month-over-month change, SUM() OVER for the running
--   total, AVG() OVER (ROWS BETWEEN ...) for a 3-month moving average.
WITH monthly AS (
    SELECT
        DATE_TRUNC('month', o.order_purchase_timestamp) AS month,
        ROUND(SUM(p.payment_value), 2) AS revenue_brl
    FROM orders o
    JOIN payments p ON p.order_id = o.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY month
)
SELECT
    TO_CHAR(month, 'YYYY-MM') AS year_month,
    revenue_brl,
    ROUND(SUM(revenue_brl) OVER (ORDER BY month), 2) AS running_total_brl,
    ROUND(100.0 * (revenue_brl
        - LAG(revenue_brl) OVER (ORDER BY month))
        / LAG(revenue_brl) OVER (ORDER BY month), 1) AS mom_growth_pct,
    ROUND(AVG(revenue_brl) OVER (
        ORDER BY month ROWS BETWEEN 2 PRECEDING AND CURRENT ROW), 2)
        AS revenue_3m_avg_brl
FROM monthly
ORDER BY month;

-- Q12. Cohort analysis: do customers acquired in a given month come back? ----
-- Question: Retention is the growth lever (Q7: only 3% ever order twice).
--   Which acquisition months kept customers, and how fast does a cohort decay?
-- Skills: CTEs, DATE_TRUNC for cohorts, month-offset arithmetic, conditional
--   aggregation to pivot retention into a matrix. A customer counts as
--   "active" in month N if they placed a delivered order N months after
--   their first order.
WITH first_orders AS (
    -- first delivered order per real customer (customer_unique_id)
    SELECT
        c.customer_unique_id,
        DATE_TRUNC('month', MIN(o.order_purchase_timestamp)) AS cohort_month
    FROM customers c
    JOIN orders o ON o.customer_id = c.customer_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
),
customer_months AS (
    -- every (customer, months-since-first-order) pair with a delivered order
    SELECT
        f.customer_unique_id,
        f.cohort_month,
        (EXTRACT(YEAR FROM DATE_TRUNC('month', o.order_purchase_timestamp))
         - EXTRACT(YEAR FROM f.cohort_month)) * 12
        + (EXTRACT(MONTH FROM DATE_TRUNC('month', o.order_purchase_timestamp))
         - EXTRACT(MONTH FROM f.cohort_month)) AS month_offset
    FROM first_orders f
    JOIN customers c ON c.customer_unique_id = f.customer_unique_id
    JOIN orders o ON o.customer_id = c.customer_id
    WHERE o.order_status = 'delivered'
    GROUP BY f.customer_unique_id, f.cohort_month, month_offset
),
cohort_sizes AS (
    SELECT cohort_month, COUNT(*) AS customers
    FROM first_orders
    GROUP BY cohort_month
)
SELECT
    TO_CHAR(cm.cohort_month, 'YYYY-MM') AS cohort_month,
    cs.customers AS cohort_size,
    COUNT(DISTINCT CASE WHEN cm.month_offset = 0 THEN cm.customer_unique_id END) AS m0,
    COUNT(DISTINCT CASE WHEN cm.month_offset = 1 THEN cm.customer_unique_id END) AS m1,
    COUNT(DISTINCT CASE WHEN cm.month_offset = 2 THEN cm.customer_unique_id END) AS m2,
    COUNT(DISTINCT CASE WHEN cm.month_offset = 3 THEN cm.customer_unique_id END) AS m3,
    COUNT(DISTINCT CASE WHEN cm.month_offset = 6 THEN cm.customer_unique_id END) AS m6,
    COUNT(DISTINCT CASE WHEN cm.month_offset = 12 THEN cm.customer_unique_id END) AS m12,
    ROUND(100.0 * COUNT(DISTINCT CASE WHEN cm.month_offset = 1 THEN cm.customer_unique_id END)
        / cs.customers, 1) AS retention_m1_pct,
    ROUND(100.0 * COUNT(DISTINCT CASE WHEN cm.month_offset = 3 THEN cm.customer_unique_id END)
        / cs.customers, 1) AS retention_m3_pct,
    ROUND(100.0 * COUNT(DISTINCT CASE WHEN cm.month_offset = 6 THEN cm.customer_unique_id END)
        / cs.customers, 1) AS retention_m6_pct
FROM customer_months cm
JOIN cohort_sizes cs ON cs.cohort_month = cm.cohort_month
GROUP BY cm.cohort_month, cs.customers
ORDER BY cm.cohort_month;

-- Q13. Time to second order ------------------------------------------------------
-- Question: For customers who DO come back, how long does it take? If the
--   second order comes fast, a well-timed nudge could create more repeat buyers.
-- Skills: ROW_NUMBER() to sequence each customer's orders, LAG() for the gap
--   between orders, PERCENTILE_CONT for the median (AVG alone hides the skew).
WITH ordered AS (
    SELECT
        c.customer_unique_id,
        o.order_purchase_timestamp,
        ROW_NUMBER() OVER (
            PARTITION BY c.customer_unique_id
            ORDER BY o.order_purchase_timestamp) AS order_no
    FROM customers c
    JOIN orders o ON o.customer_id = c.customer_id
    WHERE o.order_status = 'delivered'
),
gaps AS (
    SELECT
        customer_unique_id,
        order_no,
        EXTRACT(EPOCH FROM (order_purchase_timestamp
            - LAG(order_purchase_timestamp) OVER (
                PARTITION BY customer_unique_id
                ORDER BY order_purchase_timestamp))) / 86400 AS days_since_prev_order
    FROM ordered
)
SELECT
    COUNT(*) AS second_orders,
    ROUND(AVG(days_since_prev_order), 1) AS avg_days_to_2nd_order,
    ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP
        (ORDER BY days_since_prev_order)::NUMERIC, 1) AS median_days_to_2nd_order,
    ROUND(100.0 * SUM(CASE WHEN days_since_prev_order <= 30 THEN 1 ELSE 0 END)
        / COUNT(*), 1) AS pct_back_within_30d,
    ROUND(100.0 * SUM(CASE WHEN days_since_prev_order <= 90 THEN 1 ELSE 0 END)
        / COUNT(*), 1) AS pct_back_within_90d
FROM gaps
WHERE order_no = 2;

-- Q14. RFM segmentation -----------------------------------------------------------
-- Question: Which customers are worth the most, and who has gone quiet?
-- Skills: CTEs, NTILE(4) quartiles for recency, explicit frequency bands.
--   NOTE: NTILE is used ONLY for recency. Frequency is banded explicitly
--   (repeat = 2+ orders) because 97% of customers ordered once — NTILE on
--   frequency would split those one-time buyers arbitrarily across quartiles
--   and the "Champions" label would be meaningless. Recency is measured
--   against the last order date in the dataset (2018-10-17).
WITH rfm AS (
    SELECT
        c.customer_unique_id,
        MAX(o.order_purchase_timestamp) AS last_order,
        COUNT(DISTINCT o.order_id) AS frequency,
        SUM(p.payment_value) AS monetary
    FROM customers c
    JOIN orders o   ON o.customer_id = c.customer_id
    JOIN payments p ON p.order_id = o.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
),
scored AS (
    SELECT
        customer_unique_id,
        -- recency: days since this customer's last order, vs dataset end
        (DATE '2018-10-17' - DATE(last_order)) AS recency_days,
        frequency,
        monetary,
        NTILE(4) OVER (ORDER BY last_order ASC) AS r_quartile
    FROM rfm
)
SELECT
    CASE
        WHEN frequency >= 2 AND r_quartile = 4 THEN 'Champions (repeat + recent)'
        WHEN frequency >= 2 AND r_quartile = 3 THEN 'Loyal repeat buyers'
        WHEN frequency >= 2 THEN 'At risk (repeat, gone quiet)'
        WHEN r_quartile >= 3 THEN 'New one-time buyers'
        ELSE 'One-time, long gone'
    END AS segment,
    COUNT(*) AS customers,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS pct_of_customers,
    ROUND(SUM(monetary), 2) AS revenue_brl,
    ROUND(100.0 * SUM(monetary) / SUM(SUM(monetary)) OVER (), 1) AS pct_of_revenue,
    ROUND(AVG(frequency), 2) AS avg_orders_per_customer,
    ROUND(AVG(recency_days), 0) AS avg_recency_days
FROM scored
GROUP BY segment
ORDER BY revenue_brl DESC;

-- Q15. Category Pareto: how much of revenue do the top categories take? ----------
-- Question: Is revenue spread out or concentrated in a few categories?
-- Skills: SUM() OVER (ORDER BY ... ROWS UNBOUNDED PRECEDING) for a
--   cumulative share — the Pareto view in one window function.
WITH category_revenue AS (
    SELECT
        COALESCE(t.product_category_name_english, 'Uncategorised') AS category,
        ROUND(SUM(i.price), 2) AS revenue_brl
    FROM order_items i
    JOIN orders o    ON o.order_id = i.order_id
    JOIN products pr ON pr.product_id = i.product_id
    LEFT JOIN category_translation t
           ON t.product_category_name = pr.product_category_name
    WHERE o.order_status = 'delivered'
    GROUP BY category
),
total AS (
    SELECT SUM(revenue_brl) AS total_revenue FROM category_revenue
)
SELECT
    category,
    revenue_brl,
    ROUND(100.0 * revenue_brl / (SELECT total_revenue FROM total), 2)
        AS pct_of_revenue,
    ROUND(100.0 * SUM(revenue_brl) OVER (ORDER BY revenue_brl DESC)
        / (SELECT total_revenue FROM total), 2) AS cumulative_pct_of_revenue
FROM category_revenue
ORDER BY revenue_brl DESC
LIMIT 15;
