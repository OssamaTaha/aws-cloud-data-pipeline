-- Data quality report
SELECT
    'orders' as dataset,
    COUNT(*) as total_rows,
    COUNT(DISTINCT order_id) as unique_ids,
    COUNT(*) - COUNT(DISTINCT order_id) as duplicates,
    SUM(CASE WHEN order_id IS NULL THEN 1 ELSE 0 END) as null_ids,
    SUM(CASE WHEN quantity <= 0 THEN 1 ELSE 0 END) as invalid_quantities,
    MIN(order_date) as earliest_date,
    MAX(order_date) as latest_date
FROM "data-pipeline-dev_catalog"."processed_orders"
UNION ALL
SELECT
    'exchange_rates',
    COUNT(*),
    COUNT(DISTINCT CONCAT(base_currency, target_currency, effective_date)),
    COUNT(*) - COUNT(DISTINCT CONCAT(base_currency, target_currency, effective_date)),
    SUM(CASE WHEN base_currency IS NULL THEN 1 ELSE 0 END),
    SUM(CASE WHEN rate <= 0 THEN 1 ELSE 0 END),
    MIN(effective_date),
    MAX(effective_date)
FROM "data-pipeline-dev_catalog"."processed_exchange_rates";
