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


