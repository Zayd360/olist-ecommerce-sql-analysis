-- ============================================================================
-- Olist Brazilian E-Commerce — Business Analysis, PostgreSQL version
-- Direct port of analysis.sql (Q1–Q10) with PostgreSQL syntax:
--   strftime('%Y-%m', ts)  ->  TO_CHAR(ts, 'YYYY-MM')
--   julianday(a) - julianday(b)  ->  EXTRACT(EPOCH FROM (a - b)) / 86400
-- Everything else (CTEs, window functions, joins) is the same.
-- Revenue convention is unchanged: SUM(payments.payment_value) for DELIVERED
-- orders only. Category / seller revenue uses order_items.price.
-- Run:  psql -U postgres -d olist -f postgres/analysis_pg.sql
-- ============================================================================

-- Q1. Monthly revenue trend ---------------------------------------------------
SELECT
    TO_CHAR(o.order_purchase_timestamp, 'YYYY-MM') AS year_month,
    COUNT(DISTINCT o.order_id)                     AS order_count,
    ROUND(SUM(p.payment_value), 2)                 AS revenue_brl,
    ROUND(SUM(p.payment_value) / COUNT(DISTINCT o.order_id), 2) AS avg_order_value_brl
FROM orders o
JOIN payments p ON p.order_id = o.order_id
WHERE o.order_status = 'delivered'
GROUP BY year_month
ORDER BY year_month;

-- Q2. Top 10 product categories by revenue ------------------------------------
SELECT
    COALESCE(t.product_category_name_english, 'Uncategorised') AS category,
    COUNT(DISTINCT i.order_id) AS orders,
    ROUND(SUM(i.price), 2)     AS revenue_brl
FROM order_items i
JOIN orders o    ON o.order_id = i.order_id
JOIN products pr ON pr.product_id = i.product_id
LEFT JOIN category_translation t
       ON t.product_category_name = pr.product_category_name
WHERE o.order_status = 'delivered'
GROUP BY category
ORDER BY revenue_brl DESC
LIMIT 10;

-- Q3. Top 10 states by revenue --------------------------------------------------
SELECT
    c.customer_state           AS state,
    COUNT(DISTINCT o.order_id) AS orders,
    ROUND(SUM(p.payment_value), 2) AS revenue_brl,
    ROUND(SUM(p.payment_value) / COUNT(DISTINCT o.order_id), 2) AS avg_order_value_brl
FROM customers c
JOIN orders o   ON o.customer_id = c.customer_id
JOIN payments p ON p.order_id = o.order_id
WHERE o.order_status = 'delivered'
GROUP BY c.customer_state
HAVING COUNT(DISTINCT o.order_id) >= 100
ORDER BY revenue_brl DESC
LIMIT 10;

-- Q4. Payment method mix ---------------------------------------------------------
SELECT
    p.payment_type,
    COUNT(DISTINCT p.order_id) AS orders,
    ROUND(100.0 * COUNT(DISTINCT p.order_id)
        / (SELECT COUNT(DISTINCT order_id) FROM payments
           WHERE order_id IN (SELECT order_id FROM orders
                              WHERE order_status = 'delivered')), 2) AS pct_of_orders,
    ROUND(SUM(p.payment_value), 2) AS revenue_brl,
    ROUND(100.0 * SUM(p.payment_value)
        / (SELECT SUM(payment_value) FROM payments
           WHERE order_id IN (SELECT order_id FROM orders
                              WHERE order_status = 'delivered')), 2) AS pct_of_revenue,
    ROUND(AVG(p.payment_installments), 2) AS avg_installments
FROM payments p
JOIN orders o ON o.order_id = p.order_id
WHERE o.order_status = 'delivered'
GROUP BY p.payment_type
ORDER BY revenue_brl DESC;

-- Q5. Delivery performance by state ----------------------------------------------
SELECT
    c.customer_state AS state,
    COUNT(*) AS delivered_orders,
    ROUND(AVG(EXTRACT(EPOCH FROM
        (o.order_delivered_customer_date - o.order_purchase_timestamp)) / 86400), 1)
        AS avg_delivery_days,
    ROUND(100.0 * AVG(CASE
        WHEN o.order_delivered_customer_date > o.order_estimated_delivery_date
        THEN 1.0 ELSE 0.0 END), 1) AS pct_late
FROM orders o
JOIN customers c ON c.customer_id = o.customer_id
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL
  AND o.order_estimated_delivery_date IS NOT NULL
GROUP BY c.customer_state
HAVING COUNT(*) >= 500
ORDER BY pct_late DESC;

-- Q6. Review scores — distribution and worst categories ---------------------------
WITH category_reviews AS (
    SELECT
        COALESCE(t.product_category_name_english, 'Uncategorised') AS category,
        r.review_score AS score
    FROM reviews r
    JOIN order_items i ON i.order_id = r.order_id
    JOIN products pr   ON pr.product_id = i.product_id
    LEFT JOIN category_translation t
           ON t.product_category_name = pr.product_category_name
)
SELECT
    category,
    COUNT(*) AS reviews,
    ROUND(AVG(score), 2) AS avg_review_score,
    ROUND(100.0 * SUM(CASE WHEN score = 5 THEN 1 ELSE 0 END) / COUNT(*), 1) AS pct_five_star,
    ROUND(100.0 * SUM(CASE WHEN score = 1 THEN 1 ELSE 0 END) / COUNT(*), 1) AS pct_one_star
FROM category_reviews
GROUP BY category
HAVING COUNT(*) >= 100
ORDER BY avg_review_score ASC
LIMIT 5;

-- Q7. Repeat customers -------------------------------------------------------------
WITH customer_orders AS (
    SELECT
        c.customer_unique_id,
        COUNT(DISTINCT o.order_id) AS order_count,
        SUM(p.payment_value)       AS customer_revenue
    FROM customers c
    JOIN orders o   ON o.customer_id = c.customer_id
    JOIN payments p ON p.order_id = o.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
)
SELECT
    CASE WHEN order_count > 1 THEN 'Repeat (2+ orders)' ELSE 'One-time' END AS customer_type,
    COUNT(*) AS customers,
    ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM customer_orders), 2) AS pct_of_customers,
    ROUND(SUM(customer_revenue), 2) AS revenue_brl,
    ROUND(100.0 * SUM(customer_revenue) / (SELECT SUM(customer_revenue) FROM customer_orders), 2) AS pct_of_revenue
FROM customer_orders
GROUP BY customer_type
ORDER BY revenue_brl DESC;

-- Q8. Monthly running total of revenue ----------------------------------------------
WITH monthly AS (
    SELECT
        TO_CHAR(o.order_purchase_timestamp, 'YYYY-MM') AS year_month,
        ROUND(SUM(p.payment_value), 2) AS revenue_brl
    FROM orders o
    JOIN payments p ON p.order_id = o.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY year_month
)
SELECT
    year_month,
    revenue_brl,
    ROUND(SUM(revenue_brl) OVER (ORDER BY year_month), 2) AS running_total_brl
FROM monthly
ORDER BY year_month;

-- Q9. Top 3 products by revenue in each of the top 5 categories ---------------------
WITH category_revenue AS (
    SELECT
        COALESCE(t.product_category_name_english, 'Uncategorised') AS category,
        ROUND(SUM(i.price), 2) AS category_revenue
    FROM order_items i
    JOIN orders o    ON o.order_id = i.order_id
    JOIN products pr ON pr.product_id = i.product_id
    LEFT JOIN category_translation t
           ON t.product_category_name = pr.product_category_name
    WHERE o.order_status = 'delivered'
    GROUP BY category
    ORDER BY category_revenue DESC
    LIMIT 5
),
product_revenue AS (
    SELECT
        COALESCE(t.product_category_name_english, 'Uncategorised') AS category,
        i.product_id AS product_id,
        ROUND(SUM(i.price), 2) AS product_revenue,
        COUNT(DISTINCT i.order_id) AS orders
    FROM order_items i
    JOIN orders o    ON o.order_id = i.order_id
    JOIN products pr ON pr.product_id = i.product_id
    LEFT JOIN category_translation t
           ON t.product_category_name = pr.product_category_name
    WHERE o.order_status = 'delivered'
      AND COALESCE(t.product_category_name_english, 'Uncategorised')
          IN (SELECT category FROM category_revenue)
    GROUP BY category, i.product_id
)
SELECT category, product_id, orders, product_revenue
FROM (
    SELECT
        category, product_id, orders, product_revenue,
        RANK() OVER (PARTITION BY category ORDER BY product_revenue DESC) AS rnk
    FROM product_revenue
) ranked
WHERE rnk <= 3
ORDER BY category, rnk;

-- Q10. Seller concentration -----------------------------------------------------------
WITH seller_revenue AS (
    SELECT
        i.seller_id AS seller_id,
        ROUND(SUM(i.price), 2) AS revenue_brl,
        COUNT(DISTINCT i.order_id) AS orders
    FROM order_items i
    JOIN orders o ON o.order_id = i.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY i.seller_id
),
total AS (
    SELECT SUM(revenue_brl) AS total_revenue FROM seller_revenue
),
top10 AS (
    SELECT seller_id, revenue_brl, orders FROM seller_revenue
    ORDER BY revenue_brl DESC
    LIMIT 10
)
SELECT
    seller_id,
    orders,
    revenue_brl,
    ROUND(100.0 * revenue_brl / (SELECT total_revenue FROM total), 2) AS pct_of_total_revenue
FROM top10
UNION ALL
SELECT
    'ALL OTHER SELLERS' AS seller_id,
    (SELECT SUM(orders) FROM seller_revenue
     WHERE seller_id NOT IN (SELECT seller_id FROM top10)) AS orders,
    (SELECT total_revenue FROM total)
        - (SELECT SUM(revenue_brl) FROM top10) AS revenue_brl,
    ROUND(100.0 * ((SELECT total_revenue FROM total)
        - (SELECT SUM(revenue_brl) FROM top10))
        / (SELECT total_revenue FROM total), 2) AS pct_of_total_revenue
ORDER BY revenue_brl DESC;
