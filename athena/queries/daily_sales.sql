-- Daily sales summary
SELECT
    order_date,
    COUNT(DISTINCT order_id) as total_orders,
    SUM(quantity) as total_items,
    ROUND(AVG(discount_pct), 2) as avg_discount_pct
FROM "data-pipeline-dev_catalog"."processed_orders"
WHERE order_date >= DATE_ADD('day', -30, CURRENT_DATE)
GROUP BY order_date
ORDER BY order_date DESC;
