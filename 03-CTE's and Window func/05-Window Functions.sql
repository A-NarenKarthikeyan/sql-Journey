SELECT *, order_date-prev_order_date FROM(
SELECT
	customer_id ,
	order_id,
	order_date,
	LAG(order_date) OVER(PARTITION BY customer_id ORDER BY order_id) AS prev_order_date 
FROM orders 
WHERE customer_id = 101 OR customer_id =112) t

WITH gaps AS (
SELECT
	customer_id ,
	order_id,
	order_date,
	order_date - LAG(order_date) OVER(PARTITION BY customer_id ORDER BY order_date , order_id) AS gap_days
FROM orders 
WHERE order_status <>'Cancelled'
)
SELECT
	c.full_name ,
	COUNT(*) AS orders ,
	ROUND(AVG(g.gap_days),1) AS avg_days_between_orders 
FROM gaps g JOIN customers c  ON g.customer_id = c.customer_id
GROUP BY c.customer_id ,c.full_name HAVING COUNT(*) >= 2
ORDER BY avg_days_between_orders, c.full_name

WITH orders AS (
SELECT
	customer_id ,
	order_id ,
	order_date ,
	order_date - LAG(order_date) OVER(PARTITION BY customer_id ORDER BY order_date , order_id) AS prev_order,
	LEAD(order_id ) OVER(PARTITION BY customer_id ORDER BY order_date , order_id) AS next_order
FROM orders
)
SELECT
	customer_id,
	order_id,
	order_date ,
	prev_order AS days_to_next
FROM orders 
WHERE prev_order <=14 AND prev_order IS NOT NULL

WITH month_rev AS (
SELECT
	DATE_TRUNC('Month',o.order_date) AS month,
	ROUND(SUM(oi.quantity * oi.unit_price * (1-COALESCE(oi.discount_pct,0)/100.0)),2) AS revenue
FROM orders o JOIN order_items oi ON o.order_id = oi.order_id AND o.order_status <> 'Cancelled'
GROUP BY 1
)
SELECT
	* ,
	LAG(revenue) OVER(ORDER BY month ) AS pre_month_rev,
	ROUND((revenue -LAG(revenue) OVER(ORDER BY month ))*100.0 / LAG(revenue)OVER(ORDER BY month),2)  AS mom_change_pct
FROM month_rev

SELECT sale_date,
       revenue,
       SUM(revenue) OVER (ORDER BY sale_date) AS running_revenue
FROM daily_sales
WHERE channel = 'Online'
  AND sale_date < DATE '2026-07-11'
ORDER BY sale_date;


WITH mtd AS (
    SELECT sale_date, channel, revenue,
           SUM(revenue) OVER (PARTITION BY channel, DATE_TRUNC('month', sale_date)
                              ORDER BY sale_date) AS mtd_revenue
    FROM daily_sales
)
SELECT sale_date, channel, revenue, mtd_revenue
FROM mtd
WHERE sale_date BETWEEN DATE '2026-08-29' AND DATE '2026-09-03'
ORDER BY channel, sale_date

WITH ma AS (
    SELECT sale_date, revenue,
           ROUND(AVG(revenue) OVER (ORDER BY sale_date
                                    ROWS BETWEEN 6 PRECEDING AND CURRENT ROW), 2) AS ma_7d,
           COUNT(*) OVER (ORDER BY sale_date
                          ROWS BETWEEN 6 PRECEDING AND CURRENT ROW)               AS days_in_window
    FROM daily_sales
    WHERE channel = 'Online'
)
SELECT sale_date, revenue, ma_7d, days_in_window
FROM ma
WHERE sale_date BETWEEN DATE '2026-09-24' AND DATE '2026-09-30'
ORDER BY sale_date;

WITH ma AS (
    SELECT sale_date, revenue,
           ROUND(AVG(revenue) OVER (ORDER BY sale_date
                                    ROWS BETWEEN 6 PRECEDING AND CURRENT ROW), 2) AS ma_7d,
			ROUND(AVG(revenue) OVER (ORDER BY sale_date
                                    RANGE BETWEEN INTERVAL '6 days'PRECEDING AND CURRENT ROW ), 2) AS ma_7d_range,
           COUNT(*) OVER (ORDER BY sale_date
                          RANGE BETWEEN INTERVAL '6 days'PRECEDING AND CURRENT ROW)               AS days_in_range
    FROM daily_sales
    WHERE channel = 'Store'
)
SELECT sale_date, revenue, ma_7d,ma_7d_range, days_in_range
FROM ma
WHERE sale_date BETWEEN DATE '2026-08-13' AND DATE '2026-08-23'
ORDER BY sale_date;

WITH customer_spend AS (
    SELECT c.customer_id, c.full_name,
           SUM(oi.quantity * oi.unit_price * (1 - COALESCE(oi.discount_pct, 0) / 100.0)) AS spend
    FROM customers c
    JOIN orders o       ON o.customer_id = c.customer_id
    JOIN order_items oi ON oi.order_id   = o.order_id
    WHERE o.order_status <> 'Cancelled'
    GROUP BY c.customer_id, c.full_name
)
SELECT full_name,
       ROUND(spend, 2) AS spend,
       ROUND(100.0 * SUM(spend) OVER (ORDER BY spend DESC, customer_id
                                      ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)
                   / SUM(spend) OVER (), 1) AS cum_share_pct
FROM customer_spend
ORDER BY spend DESC, customer_id;

WITH d AS (
    SELECT sale_date, revenue,
           LAG(revenue) OVER (ORDER BY sale_date) AS prev_revenue
    FROM daily_sales
    WHERE channel = 'Online'
)
SELECT SUM(CASE WHEN revenue > prev_revenue THEN 1 ELSE 0 END) AS up_days,
       SUM(CASE WHEN revenue < prev_revenue THEN 1 ELSE 0 END) AS down_days,
       SUM(CASE WHEN revenue = prev_revenue THEN 1 ELSE 0 END) AS flat_days,
       SUM( CASE WHEN  prev_revenue IS NULL THEN 1 ELSE 0 END) no_previous
FROM d;

WITH d AS (
SELECT sale_date, revenue,
           LAG(revenue) OVER (ORDER BY sale_date) AS prev_revenue
    FROM daily_sales
    WHERE channel = 'Online'
)
SELECT 
	*,
	revenue - prev_revenue AS jump 
FROM d 
ORDER BY jump  DESC NULLS LAST
LIMIT 3

WITH w AS (

	SELECT
		sale_date ,
		SUM(revenue) OVER(ORDER BY sale_date ROWS BETWEEN 2 PRECEDING AND CURRENT ROW) AS rev_3d,
		COUNT(*) OVER(ORDER BY sale_date ROWS BETWEEN 2 PRECEDING AND CURRENT ROW) AS n
	FROM daily_sales
	WHERE channel ='Online'
)
SELECT
	sale_date ,
	sale_date - 2 AS start_window ,
	rev_3d
FROM w
WHERE n=3 
ORDER BY rev_3d DESC , sale_date 
LIMIT 1 


