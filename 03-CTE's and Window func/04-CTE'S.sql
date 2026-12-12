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
	ROUND(oi.quantity * oi.unit_price,2),
	ROUND(SUM(oi.quantity * oi.unit_price*(1-COALESCE(discount_pct,0)/100.0)) OVER(PARTITION BY oi.order_id ),2) AS order_total,
	ROUND(100*oi.quantity * oi.unit_price /ROUND(SUM(oi.quantity * oi.unit_price*(1-COALESCE(discount_pct,0)/100.0)) OVER(PARTITION BY oi.order_id ),2),1) AS lines_share_pct
FROM order_items oi LEFT JOIN products p ON oi.product_id = p.product_id
WHERE oi.order_id >=1001 AND oi.order_id <=1005
ORDER BY 1