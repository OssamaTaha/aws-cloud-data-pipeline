-- Exchange rate trends
SELECT
    base_currency,
    target_currency,
    effective_date,
    rate,
    LAG(rate) OVER (PARTITION BY base_currency, target_currency ORDER BY effective_date) as prev_rate,
    ROUND((rate - LAG(rate) OVER (PARTITION BY base_currency, target_currency ORDER BY effective_date)) 
          / LAG(rate) OVER (PARTITION BY base_currency, target_currency ORDER BY effective_date) * 100, 4) as change_pct
FROM "data-pipeline-dev_catalog"."processed_exchange_rates"
WHERE base_currency = 'USD'
  AND effective_date >= DATE_ADD('day', -30, CURRENT_DATE)
ORDER BY target_currency, effective_date DESC;
