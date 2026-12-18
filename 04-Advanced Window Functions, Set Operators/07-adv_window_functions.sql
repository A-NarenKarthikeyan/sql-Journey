WITH c AS (
SELECT
	c.customer_id,
	c.full_name,
	ROUND(SUM(oi.quantity * oi.unit_price * (1-COALESCE(oi.discount_pct,0)/100.0)),2) AS spend
FROM customers c JOIN orders o ON c.customer_id = o.customer_id AND o.order_status <>'Cancelled'
JOIN order_items oi ON oi.order_id = o.order_id
GROUP BY 1,2
)
SELECT
	full_name,
	spend ,
	NTILE(4) OVER(ORDER BY spend DESC ,customer_id) AS spend_quartile
FROM c

WITH c AS (
SELECT
	c.customer_id,
	c.full_name,
	ROUND(SUM(oi.quantity * oi.unit_price * (1-COALESCE(oi.discount_pct,0)/100.0)),2) AS spend
FROM customers c JOIN orders o ON c.customer_id = o.customer_id AND o.order_status <>'Cancelled'
JOIN order_items oi ON oi.order_id = o.order_id
GROUP BY 1,2
),
tile AS (
SELECT
	full_name,
	spend ,
	NTILE(4) OVER(ORDER BY spend DESC ,customer_id) AS spend_quartile
FROM c
)
SELECT
	spend_quartile,
	COUNT(*) AS customers ,
	SUM(spend) AS total_spend,
	MIN(spend) AS min_spend,
	MAX(spend) AS max_spend
FROM tile
GROUP BY spend_quartile
ORDER BY spend_quartile

WITH o AS (
SELECT
	o.order_id,
	ROUND(SUM(oi.quantity * oi.unit_price * (1-COALESCE(oi.discount_pct,0)/100.0)),2) AS spend
FROM  orders o JOIN  order_items oi ON oi.order_id = o.order_id AND o.order_status <>'Cancelled'
GROUP BY 1
)
SELECT
	COUNT(*) AS orders,
	ROUND(AVG(spend),2) AS mean_orders ,
	ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY spend) ::NUMERIC,2) AS median_order,
	ROUND(PERCENTILE_CONT(0.9) WITHIN GROUP (ORDER BY spend) ::NUMERIC,2) AS p90_order
FROM o

WITH o AS (
SELECT
	c.city,
	o.order_id,
	ROUND(SUM(oi.quantity * oi.unit_price * (1-COALESCE(oi.discount_pct,0)/100.0)),2) AS spend
FROM  orders o JOIN  order_items oi ON oi.order_id = o.order_id AND o.order_status <>'Cancelled'
JOIN customers c ON c.customer_id = o.customer_id
GROUP BY 1,2
)
SELECT
	city,
	COUNT(*) AS orders,
	ROUND(AVG(spend),2) AS mean_orders ,
	ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY spend) ::NUMERIC,2) AS median_order,
	ROUND(PERCENTILE_CONT(0.9) WITHIN GROUP (ORDER BY spend) ::NUMERIC,2) AS p90_order
FROM o
GROUP BY 1 HAVING COUNT(*) >=4 
ORDER BY median_order DESC , city

WITH d  AS (
SELECT
	c.customer_id,
	o.order_id,
	o.order_date,
	ROUND(SUM(oi.quantity * oi.unit_price * (1-COALESCE(oi.discount_pct,0)/100.0)),2) AS order_total
FROM customers c JOIN orders o ON c.customer_id = o.customer_id AND o.order_status <>'Cancelled'
JOIN order_items oi ON o.order_id = oi.order_id 
WHERE c.customer_id = 101 OR c.customer_id = 106
GROUP BY 1,2,3
)
, ov AS (
SELECT 
	* ,
	FIRST_VALUE(order_total) OVER(PARTITION BY customer_id ORDER BY order_id) AS first_order_total,
	LAST_VALUE(order_total) OVER(PARTITION BY customer_id ORDER BY order_id ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING ) AS last_order_total
FROM d
)
SELECT
	* ,
	ROUND((last_order_total - first_order_total)*100.0/first_order_total,2) AS chage_first_to_last_pct
FROM ov

SELECT
	DISTINCT c.customer_id,
   	c.full_name 
FROM customers c JOIN orders o ON c.customer_id = o.customer_id AND o.order_status <>'Cancelled'
WHERE o.order_date >= '2026-01-01' AND o.order_date <= '2026-03-31'
INTERSECT
SELECT
	DISTINCT c.customer_id,
   	c.full_name 
FROM customers c JOIN orders o ON c.customer_id = o.customer_id AND o.order_status <>'Cancelled'
WHERE o.order_date >= '2026-07-01' AND o.order_date <= '2026-09-30'
ORDER BY 1

SELECT
	DISTINCT c.customer_id,
   	c.full_name 
FROM customers c JOIN orders o ON c.customer_id = o.customer_id AND o.order_status <>'Cancelled'
WHERE o.order_date >= '2026-07-01' AND o.order_date <= '2026-09-30'

EXCEPT
SELECT
	DISTINCT c.customer_id,
   	c.full_name 
FROM customers c JOIN orders o ON c.customer_id = o.customer_id AND o.order_status <>'Cancelled'
WHERE o.order_date >= '2026-01-01' AND o.order_date <= '2026-03-31'
ORDER BY 1

SELECT
	DISTINCT c.customer_id,
   	c.full_name 
FROM customers c JOIN orders o ON c.customer_id = o.customer_id AND o.order_status <>'Cancelled'
WHERE o.order_date >= '2026-01-01' AND o.order_date <= '2026-03-31'
UNION
SELECT
	DISTINCT c.customer_id,
   	c.full_name 
FROM customers c JOIN orders o ON c.customer_id = o.customer_id AND o.order_status <>'Cancelled'
WHERE o.order_date >= '2026-07-01' AND o.order_date <= '2026-09-30'
ORDER BY 1

SELECT o.order_date AS activity_date, 'Order placed' AS activity, 'order ' || o.order_id AS reference
FROM orders o
WHERE o.customer_id = 107
UNION ALL
SELECT o.ship_date, 'Order shipped', 'order ' || o.order_id
FROM orders o
WHERE o.customer_id = 107 AND o.ship_date IS NOT NULL
UNION ALL
SELECT p.paid_on, 'Payment', 'payment ' || p.payment_id
FROM payments p
JOIN orders o ON o.order_id = p.order_id
WHERE o.customer_id = 107
UNION ALL
SELECT r.return_date, 'Return', 'item ' || r.order_item_id
FROM returns r
JOIN order_items oi ON oi.order_item_id = r.order_item_id
JOIN orders o       ON o.order_id = oi.order_id
WHERE o.customer_id = 107
ORDER BY activity_date, activity, reference;


SELECT d::date AS day
FROM generate_series(DATE '2026-08-13', DATE '2026-08-17', INTERVAL '1 day') AS d;

WITH weeks AS (
    SELECT generate_series(DATE '2026-01-05', DATE '2026-09-28', INTERVAL '7 days')::date AS week_start
),
wk AS (
    SELECT w.week_start, COUNT(o.order_id) AS orders
    FROM weeks w
    LEFT JOIN orders o
           ON o.order_date >= w.week_start
          AND o.order_date <  w.week_start + 7
          AND o.order_status <> 'Cancelled'
    GROUP BY w.week_start
)
SELECT COUNT(*)                                   AS weeks,
       COUNT(*) FILTER (WHERE orders = 0)         AS empty_weeks,
       MIN(week_start) FILTER (WHERE orders = 0)  AS first_empty_week
FROM wk;

SELECT d::date AS sale_date,
       COALESCE(s.revenue, 0) AS revenue
FROM generate_series(DATE '2026-08-13', DATE '2026-08-17', INTERVAL '1 day') AS d
LEFT JOIN daily_sales s
       ON s.sale_date = d::date
      AND s.channel = 'Store'
ORDER BY sale_date;


SELECT c.full_name,
       COUNT(DISTINCT o.order_id) AS orders,
       STRING_AGG(DISTINCT COALESCE(cat.category_name, 'Uncategorised'), ', '
                  ORDER BY COALESCE(cat.category_name, 'Uncategorised')) AS categories
FROM customers c
JOIN orders o       ON o.customer_id = c.customer_id
JOIN order_items oi ON oi.order_id   = o.order_id
JOIN products p     ON p.product_id  = oi.product_id
LEFT JOIN categories cat ON cat.category_id = p.category_id
WHERE o.order_status <> 'Cancelled'
GROUP BY c.customer_id, c.full_name
ORDER BY orders DESC, c.full_name
LIMIT 8

SELECT c.city,
       COUNT(*)                                             AS orders,
       COUNT(*) FILTER (WHERE o.order_status = 'Delivered') AS delivered,
       COUNT(*) FILTER (WHERE o.order_status = 'Returned')  AS returned,
       COUNT(*) FILTER (WHERE o.order_status = 'Cancelled') AS cancelled,
       ROUND(100.0 * COUNT(*) FILTER (WHERE o.order_status IN ('Returned', 'Cancelled'))
                   / COUNT(*), 1) AS lost_pct
FROM orders o
JOIN customers c ON c.customer_id = o.customer_id
GROUP BY c.city
ORDER BY orders DESC, c.city

WITH order_totals AS (
    SELECT o.order_id, o.customer_id, o.order_date,
           SUM(oi.quantity * oi.unit_price * (1 - COALESCE(oi.discount_pct, 0) / 100.0)) AS order_total
    FROM orders o
    JOIN order_items oi ON oi.order_id = o.order_id
    WHERE o.order_status <> 'Cancelled'
    GROUP BY o.order_id, o.customer_id, o.order_date
),
customer_spend AS (
    SELECT c.customer_id, c.full_name, SUM(t.order_total) AS spend
    FROM customers c
    JOIN order_totals t ON t.customer_id = c.customer_id
    GROUP BY c.customer_id, c.full_name
),
prof AS (
    SELECT customer_id, COUNT(*) AS orders,
           MIN(order_date) AS first_order, MAX(order_date) AS latest_order
    FROM order_totals
    GROUP BY customer_id
),
cats AS (
    SELECT o.customer_id,
           STRING_AGG(DISTINCT COALESCE(cat.category_name, 'Uncategorised'), ', '
                      ORDER BY COALESCE(cat.category_name, 'Uncategorised')) AS categories
    FROM orders o
    JOIN order_items oi ON oi.order_id = o.order_id
    JOIN products p     ON p.product_id = oi.product_id
    LEFT JOIN categories cat ON cat.category_id = p.category_id
    WHERE o.order_status <> 'Cancelled'
    GROUP BY o.customer_id
)
SELECT s.full_name,
       NTILE(4) OVER (ORDER BY s.spend DESC, s.customer_id) AS spend_quartile,
       p.orders, p.first_order, p.latest_order,
       DATE '2026-09-30' - p.latest_order AS days_since_last,
       CASE WHEN DATE '2026-09-30' - p.latest_order <= 30 THEN 'Active'
            WHEN DATE '2026-09-30' - p.latest_order <= 90 THEN 'At risk'
            ELSE 'Lapsed' END AS status,
       c.categories
FROM customer_spend s
JOIN prof p ON p.customer_id = s.customer_id
JOIN cats c ON c.customer_id = s.customer_id
ORDER BY s.spend DESC, s.customer_id
LIMIT 6