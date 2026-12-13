-- ============================================================================
-- Verification: PostgreSQL results vs the SQLite-verified numbers
-- Expected values come from results/results.md (real runs against
-- ecommerce.db). Money is NUMERIC in PostgreSQL but was REAL (float) in
-- SQLite, so totals may differ by a few cents — the tolerance below is
-- R$ 1.00 for money and 0.05 for percentages. Anything outside tolerance
-- means the load or a query is wrong, not a rounding difference.
-- Run:  psql -U postgres -d olist -f postgres/verify_pg.sql
-- ============================================================================

WITH checks AS (
    SELECT 'total orders' AS check_name, '99441' AS expected,
           COUNT(*)::TEXT AS actual,
           (COUNT(*) = 99441) AS pass FROM orders
    UNION ALL
    SELECT 'delivered orders', '96478', COUNT(*)::TEXT, (COUNT(*) = 96478)
    FROM orders WHERE order_status = 'delivered'
    UNION ALL
    SELECT 'total delivered revenue (R$)', '15422461.77',
           ROUND(SUM(p.payment_value), 2)::TEXT,
           (ABS(SUM(p.payment_value) - 15422461.77) <= 1.00)
    FROM orders o JOIN payments p ON p.order_id = o.order_id
    WHERE o.order_status = 'delivered'
    UNION ALL
    SELECT 'peak month Nov 2017 revenue (R$)', '1153528.05',
           ROUND(SUM(p.payment_value), 2)::TEXT,
           (ABS(SUM(p.payment_value) - 1153528.05) <= 1.00)
    FROM orders o JOIN payments p ON p.order_id = o.order_id
    WHERE o.order_status = 'delivered'
      AND TO_CHAR(o.order_purchase_timestamp, 'YYYY-MM') = '2017-11'
    UNION ALL
    SELECT 'top category health_beauty revenue (R$)', '1233131.72',
           ROUND(SUM(i.price), 2)::TEXT,
           (ABS(SUM(i.price) - 1233131.72) <= 1.00)
    FROM order_items i
    JOIN orders o ON o.order_id = i.order_id
    JOIN products pr ON pr.product_id = i.product_id
    LEFT JOIN category_translation t
           ON t.product_category_name = pr.product_category_name
    WHERE o.order_status = 'delivered'
      AND t.product_category_name_english = 'health_beauty'
    UNION ALL
    SELECT 'Sao Paulo revenue (R$)', '5770266.19',
           ROUND(SUM(p.payment_value), 2)::TEXT,
           (ABS(SUM(p.payment_value) - 5770266.19) <= 1.00)
    FROM customers c
    JOIN orders o ON o.customer_id = c.customer_id
    JOIN payments p ON p.order_id = o.order_id
    WHERE o.order_status = 'delivered' AND c.customer_state = 'SP'
    UNION ALL
    SELECT 'credit card share of delivered orders (%)', '77.02',
           ROUND(100.0 * COUNT(DISTINCT p.order_id)
               / (SELECT COUNT(DISTINCT order_id) FROM payments
                  WHERE order_id IN (SELECT order_id FROM orders
                                     WHERE order_status = 'delivered')), 2)::TEXT,
           (ABS(100.0 * COUNT(DISTINCT p.order_id)
               / (SELECT COUNT(DISTINCT order_id) FROM payments
                  WHERE order_id IN (SELECT order_id FROM orders
                                     WHERE order_status = 'delivered')) - 77.02) <= 0.05)
    FROM payments p
    JOIN orders o ON o.order_id = p.order_id
    WHERE o.order_status = 'delivered' AND p.payment_type = 'credit_card'
    UNION ALL
    SELECT 'repeat customers', '2801', COUNT(*)::TEXT, (COUNT(*) = 2801)
    FROM (
        SELECT c.customer_unique_id
        FROM customers c
        JOIN orders o ON o.customer_id = c.customer_id
        WHERE o.order_status = 'delivered'
        GROUP BY c.customer_unique_id
        HAVING COUNT(DISTINCT o.order_id) > 1
    ) repeaters
    UNION ALL
    SELECT 'avg delivery days', '12.6',
           ROUND(AVG(EXTRACT(EPOCH FROM
               (o.order_delivered_customer_date - o.order_purchase_timestamp)) / 86400), 1)::TEXT,
           (ABS(AVG(EXTRACT(EPOCH FROM
               (o.order_delivered_customer_date - o.order_purchase_timestamp)) / 86400) - 12.6) <= 0.05)
    FROM orders o
    WHERE o.order_status = 'delivered'
      AND o.order_delivered_customer_date IS NOT NULL
    UNION ALL
    SELECT 'avg review score', '4.09',
           ROUND(AVG(review_score), 2)::TEXT,
           (ABS(AVG(review_score) - 4.09) <= 0.01)
    FROM reviews
)
SELECT
    check_name,
    expected,
    actual,
    CASE WHEN pass THEN 'PASS' ELSE 'FAIL' END AS result
FROM checks;
