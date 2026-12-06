SET search_path = ahmedyanov_food, exts, public;

CREATE OR REPLACE VIEW ahmedyanov_food.how_much_money AS
WITH RECURSIVE month_series AS (
    
    SELECT date_trunc('month', MIN(order_timestamp))::date AS month_start
    FROM ahmedyanov_food.customer_order
    WHERE status = 'доставлен'
    UNION ALL
   
    SELECT (month_start + interval '1 month')::date
    FROM month_series
    WHERE month_start < (
        SELECT date_trunc('month', MAX(order_timestamp))::date
        FROM ahmedyanov_food.customer_order
        WHERE status = 'доставлен'
    )
),
order_agg AS (
    SELECT
        date_trunc('month', order_timestamp)::date AS month_start,
        SUM(order_amount) AS sum_no_commission,
        SUM(total_amount) AS sum_with_commission
    FROM ahmedyanov_food.customer_order
    WHERE status = 'доставлен'
    GROUP BY date_trunc('month', order_timestamp)::date
),
pay_agg AS (
    SELECT make_date(year, month, 1) AS month_start, SUM(amount) AS courier_pay
    FROM ahmedyanov_food.courier_pay
    GROUP BY year, month
),
base AS (
    SELECT
        ms.month_start,
        to_char(ms.month_start, 'YYYY-MM') AS year_month,
        COALESCE(oa.sum_no_commission, 0) AS sum_no_commission,
        COALESCE(oa.sum_with_commission, 0) AS sum_with_commission,
        COALESCE(oa.sum_with_commission, 0) - COALESCE(oa.sum_no_commission, 0) AS commission,
        COALESCE(pa.courier_pay, 0) AS courier_pay
    FROM month_series ms
    LEFT JOIN order_agg oa ON oa.month_start = ms.month_start
    LEFT JOIN pay_agg pa   ON pa.month_start = ms.month_start
)
SELECT
    year_month,
    sum_no_commission,
    sum_with_commission,
    commission,
    LAG(commission) OVER (ORDER BY month_start) AS prev_commission,
    commission - LAG(commission) OVER (ORDER BY month_start) AS commission_diff,
    courier_pay,
    commission - courier_pay AS net_profit
FROM base
ORDER BY month_start;