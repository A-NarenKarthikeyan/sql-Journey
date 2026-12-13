WITH customer_spend AS (
	SELECT
		c.full_name ,
		c.city ,
		ROUND(SUM(oi.quantity * oi.unit_price * (1-COALESCE(discount_pct,0)/100.0)),2) AS net_spend
	FROM customers c LEFT JOIN orders o ON  c.customer_id =o.customer_id
		JOIN order_items oi ON oi.order_id = o.order_id
	WHERE o.order_status <>'Cancelled'
	GROUP BY 1,2
),
 avg_net AS (
	SELECT 
		AVG(net_spend) as a_net
	FROM customer_spend
)
SELECT 
	* 
FROM customer_spend 
WHERE net_spend > (SELECT a_net FROM avg_net)
ORDER BY net_spend DESC

WITH customers AS (
	SELECT
		o.customer_id  ,
		ROUND(SUM(oi.quantity * oi.unit_price * (1- COALESCE(discount_pct,0)/100.0)),2) AS revenue
	FROM orders o LEFT JOIN order_items oi ON o.order_id = oi.order_id AND o.order_status <> 'Cancelled'
	GROUP BY o.customer_id
),
tire AS (
SELECT 
	COUNT(*) AS customers,
	CASE 
		WHEN revenue >= 100000 THEN 'A(100k+)'
		WHEN revenue >=25000 AND revenue < 100000 THEN 'B(25k-100k)'
		ELSE 'C(<25K)'
	END AS tire,
	SUM(revenue) AS revenue 
FROM customers
GROUP BY 2
ORDER BY 2 )
SELECT
	tire,
	customers ,
	revenue ,
	ROUND(revenue *100.0 / SUM(revenue) over(),1)
FROM tire

WITH monthly_rev AS (
	SELECT
		DATE_TRUNC('Month',o.order_date) :: DATE AS month ,
		ROUND(SUM(oi.quantity * oi.unit_price * (1-COALESCE(oi.discount_pct,0)/100.0)),2) AS revenue 
	FROM orders o LEFT JOIN order_items oi ON o.order_id = oi.order_id AND O.order_status <>'Cancelled'
	GROUP BY 1
	ORDER BY 1
),
monthly_avg AS (
	 SELECT
	 	*,
	 	ROUND(AVG(revenue) OVER(),2) AS monthly_avg
	FROM monthly_rev
)
SELECT
	* ,
	CASE 
		WHEN revenue <monthly_avg THEN 'Below average'
		ELSE 'Above average'
	END AS vs_average
FROM monthly_avg

WITH customers AS (
SELECT
	c.full_name,
	o.order_date,
	o.order_id,
	ROW_NUMBER() OVER(PARTITION BY o.customer_id ORDER BY o.order_date) AS orders
FROM customers c LEFT JOIN orders o ON c.customer_id = o.customer_id AND o.order_status <> 'Cancelled'
)
SELECT
 c.full_name ,
 c.order_id,
 c.order_date ,
 ROUND(SUM(oi.quantity * oi.unit_price * (1-COALESCE(oi.discount_pct,0)/100.0)),2) AS order_total
FROM customers c JOIN order_items oi ON c.order_id = oi.order_id
WHERE orders = 1
GROUP BY 1,2,3
ORDER BY 2

WITH recent_payment AS (
SELECT
	ROW_NUMBER() OVER(PARTITION BY order_id ORDER BY paid_on DESC) AS pay
FROM payments
)
SELECT
	SUM(pay) rows_aft_dedup
FROM recent_payment
WHERE pay = 1

WITH recent_payment AS (
SELECT
	order_id,
	payment_id,
	paid_on,
	amount,
	ROW_NUMBER() OVER(PARTITION BY order_id ORDER BY paid_on DESC) AS pay
FROM payments
)
SELECT
	order_id,
	payment_id,
	paid_on,
	amount
FROM recent_payment
WHERE pay =2

WITH products AS (
SELECT
	p.product_name ,
	COALESCE(SUM(oi.quantity),0) AS units_sold
FROM products p LEFT JOIN order_items oi ON p.product_id = oi.product_id
LEFT JOIN orders o ON oi.order_id = o.order_id AND o.order_status <>'Cancelled'
GROUP BY 1
)
SELECT
	*,
	ROW_NUMBER() OVER( ORDER BY units_sold DESC) AS row_num,
	RANK()OVER( ORDER BY units_sold DESC) AS rnk,
	DENSE_RANK()OVER( ORDER BY units_sold DESC) AS dense_rnk
FROM products

WITH products AS (
SELECT
	COALESCE(c.category_name,'Uncategorised') AS category,
	p.product_name ,
	ROUND(SUM(oi.quantity * oi.unit_price * (1-COALESCE(discount_pct,0)/100.0)),2) AS revenue
FROM categories c LEFT JOIN products p ON c.category_id = p.category_id 
LEFT JOIN order_items oi ON p.product_id = oi.product_id LEFT JOIN orders o ON 
o.order_id = oi.order_id AND o.order_status <>'Cancelled'
GROUP BY 1,2) ,
ordered AS (
SELECT 
	* ,
	DENSE_RANK() OVER(PARTITION BY category ORDER BY revenue DESC NULLS LAST ) AS rnk_in_category
FROM products)
SELECT 
	*
FROM ordered 
WHERE rnk_in_category <=2


SELECT
    oi.order_id,
    p.product_name,
    ROUND(oi.quantity * oi.unit_price * (1 - COALESCE(oi.discount_pct, 0) / 100.0), 2) AS line_value,
    ROUND(SUM(oi.quantity * oi.unit_price * (1 - COALESCE(oi.discount_pct, 0) / 100.0))
          OVER (PARTITION BY oi.order_id), 2) AS order_total,
    ROUND(100.0 * (oi.quantity * oi.unit_price * (1 - COALESCE(oi.discount_pct, 0) / 100.0))
          / SUM(oi.quantity * oi.unit_price * (1 - COALESCE(oi.discount_pct, 0) / 100.0))
            OVER (PARTITION BY oi.order_id), 1) AS line_share_pct
FROM order_items oi
JOIN products p ON p.product_id = oi.product_id
WHERE oi.order_id BETWEEN 1001 AND 1005
ORDER BY oi.order_id, oi.order_item_id;

WITH  customers AS (
SELECT
	c.city,
	c.full_name,
	ROUND(SUM(oi.quantity*oi.unit_price*(1-COALESCE(oi.discount_pct,0)/100.0)),2) AS net_spend
FROM customers c LEFT JOIN orders o ON c.customer_id = o.customer_id 
JOIN order_items oi ON oi.order_id = o.order_id AND o.order_status <> 'Cancelled'
GROUP BY 1,2
),
rnks AS (
SELECT
	*,
	RANK() OVER(PARTITION BY city ORDER BY net_spend DESC ) AS rnk
FROM customers 
)
SELECT
	city,
	full_name,
	net_spend
FROM rnks
WHERE rnk =1
ORDER BY 1

WITH order_totals AS (
    SELECT o.order_id,
           SUM(oi.quantity * oi.unit_price * (1 - COALESCE(oi.discount_pct, 0) / 100.0)) AS order_total
    FROM orders o
    JOIN order_items oi ON oi.order_id = o.order_id
    WHERE o.order_status <> 'Cancelled'
    GROUP BY o.order_id
)
SELECT (
    SELECT ROUND(order_total, 2)
    FROM (SELECT order_total,
                 DENSE_RANK() OVER (ORDER BY order_total DESC) AS dr
          FROM order_totals) t
    WHERE dr = 2
    LIMIT 1
) AS second_highest_order;


WITH order_totals AS (
    SELECT o.order_id, o.customer_id,
           SUM(oi.quantity * oi.unit_price * (1 - COALESCE(oi.discount_pct, 0) / 100.0)) AS order_total
    FROM orders o
    JOIN order_items oi ON oi.order_id = o.order_id
    WHERE o.order_status <> 'Cancelled'
    GROUP BY o.order_id, o.customer_id
),
ranked AS (
    SELECT t.*,
           DENSE_RANK() OVER (PARTITION BY customer_id ORDER BY order_total DESC) AS dr
    FROM order_totals t
)
SELECT c.full_name, r.order_id, ROUND(r.order_total, 2) AS order_total
FROM ranked r
JOIN customers c ON c.customer_id = r.customer_id
WHERE r.dr = 2
ORDER BY c.full_name, r.order_id;

WITH rep_customer AS (
    SELECT COALESCE(e.emp_name, 'Online') AS rep,
           c.full_name,
           SUM(oi.quantity * oi.unit_price * (1 - COALESCE(oi.discount_pct, 0) / 100.0)) AS revenue
    FROM orders o
    JOIN order_items oi ON oi.order_id = o.order_id
    JOIN customers c    ON c.customer_id = o.customer_id
    LEFT JOIN employees e ON e.emp_id = o.sales_rep_id
    WHERE o.order_status <> 'Cancelled'
    GROUP BY COALESCE(e.emp_name, 'Online'), c.customer_id, c.full_name
),
ranked AS (
    SELECT *,
           ROW_NUMBER() OVER (PARTITION BY rep ORDER BY revenue DESC, full_name) AS rn
    FROM rep_customer
)
SELECT rep, rn AS rank_in_rep, full_name, ROUND(revenue, 2) AS revenue
FROM ranked
WHERE rn <= 3
ORDER BY rep, rn;

WITH city AS (
SELECT
	c.city,
	ROUND(SUM(oi.quantity * oi.unit_price*(1-COALESCE(oi.discount_pct,0)/100.0)),2) AS revenue
FROM customers c JOIN orders o ON o.customer_id = c.customer_id AND o.order_status <>'Cancelled'
JOIN order_items oi ON oi.order_id = o.order_id 
GROUP BY 1 
),
pct AS (
SELECT 
	*,
	ROUND(revenue *100.0 / SUM(revenue) OVER(),1) AS share_pct 
FROM city
)
SELECT 
	*,
	DENSE_RANK() OVER(ORDER BY share_pct DESC) AS rnk
FROM pct


WITH RECURSIVE org AS (
    SELECT emp_id, emp_name, job_title, 1 AS level, emp_name::text AS reporting_chain
    FROM employees
    WHERE manager_id IS NULL
    UNION ALL
    SELECT e.emp_id, e.emp_name, e.job_title, o.level + 1,
           o.reporting_chain || ' > ' || e.emp_name
    FROM employees e
    JOIN org o ON e.manager_id = o.emp_id
)
SELECT emp_name, job_title, level, reporting_chain
FROM org
ORDER BY reporting_chain;