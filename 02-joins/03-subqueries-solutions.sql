SELECT
	ROUND(AVG(quantity * unit_price * (1-COALESCE(discount_pct,0)/100.0)),2) AS avg_line_value
FROM order_items


SELECT COUNT(line_value) AS lines_above_avg FROM (
SELECT
	ROUND(quantity * unit_price * (1-COALESCE(discount_pct,0)/100.0),2) AS line_value
FROM order_items )
WHERE line_value > (SELECT
	ROUND(AVG(quantity * unit_price * (1-COALESCE(discount_pct,0)/100.0)),2) AS avg_line_value
FROM order_items)


SELECT order_item_id,order_id,product_name,line_value FROM (
SELECT 
	oi.order_item_id,oi.order_id,p.product_name,
	ROUND(oi.quantity * oi.unit_price * (1-COALESCE(oi.discount_pct,0)/100.0),2) AS line_value
FROM order_items oi JOIN products p ON oi.product_id = p.product_id)
WHERE line_value > (SELECT
	ROUND(AVG(quantity * unit_price * (1-COALESCE(discount_pct,0)/100.0)),2) AS avg_line_value
FROM order_items) 
ORDER BY line_value DESC ,order_item_id LIMIT 5 

SELECT DISTINCT customer_id , full_name, city FROM (
SELECT
	cs.customer_id,
	cs.full_name,
	cs.city
FROM products p JOIN order_items oi ON p.product_id = oi.product_id 
JOIN categories c ON p.category_id = c.category_id AND c.category_name = 'Furniture'
JOIN orders o ON oi.order_id = o.order_id JOIN customers cs ON o.customer_id = cs.customer_id) WHERE customer_id NOT IN(

SELECT
	cs.customer_id
FROM products p JOIN order_items oi ON p.product_id = oi.product_id 
JOIN categories c ON p.category_id = c.category_id AND c.category_name = 'Apparel'
JOIN orders o ON oi.order_id = o.order_id JOIN customers cs ON o.customer_id = cs.customer_id)
ORDER BY customer_id



SELECT
	c.full_name,
	o.order_id,
	o.order_date,
	o.order_status
FROM customers c JOIN orders o ON c.customer_id = o.customer_id
WHERE o.order_status <> 'Cancelled' AND o.order_date = (SELECT
 																MAX(o2.order_date)
																 FROM orders o2 
																 WHERE o2.customer_id = o.customer_id AND 
																 o2.order_status <> 'Cancelled')
ORDER BY c.full_name ,o.order_id


SELECT
	c.customer_id ,
	c.full_name,
	c.city
FROM customers c 
WHERE EXISTS (
	SELECT
		 1
	FROM orders o 
	JOIN order_items oi ON o.order_id = oi.order_id
	JOIN returns r  ON  oi.order_item_id = r.order_item_id
	WHERE o.customer_id = c.customer_id 
)
ORDER BY c.customer_id 


SELECT
	c.customer_id,
	c.full_name 
FROM customers c
WHERE  EXISTS (
	SELECT
		 1
	FROM orders o 
	JOIN order_items oi ON o.order_id = oi.order_id 
	WHERE o.customer_id = c.customer_id  AND o.order_status <>'Cancelled'
) AND NOT EXISTS (
SELECT
		 1
	FROM orders o 
	JOIN order_items oi ON o.order_id = oi.order_id
	JOIN returns r  ON  oi.order_item_id = r.order_item_id
	WHERE o.customer_id = c.customer_id 
)
ORDER BY c.customer_id

SELECT t.full_name,t.spend
FROM(
SELECT
	c.full_name ,
	ROUND(SUM(oi.quantity * oi.unit_price * (1-COALESCE(discount_pct,0)/100.0)),2)AS spend
FROM customers c
JOIN orders o ON  c.customer_id = o.customer_id AND o.order_status ='Delivered'
JOIN order_items oi  ON o.order_id = oi.order_id
GROUP BY c.full_name)t
WHERE t.spend> 	(SELECT AVG(s.spend) FROM (
			SELECT
	c.full_name ,
	ROUND(SUM(oi.quantity * oi.unit_price * (1-COALESCE(discount_pct,0)/100.0)),2)AS spend
FROM customers c
JOIN orders o ON  c.customer_id = o.customer_id AND o.order_status ='Delivered'
JOIN order_items oi  ON o.order_id = oi.order_id
GROUP BY c.full_name) s
)
ORDER BY t.spend DESC 

SELECT
	CASE	
		WHEN oi.quantity * oi.unit_price < 5000 THEN '1-Small(<5k)'
		WHEN oi.quantity * oi.unit_price >=5000 AND oi.quantity * oi.unit_price <25000 THEN '2-Medium(5K-25K)'
	    ELSE '3-Large(25k+)'
	END AS value_band,
	COUNT(*) AS orders,
	SUM(oi.quantity * oi.unit_price) AS revenue
FROM order_items oi
RIGHT JOIN orders o ON oi.order_id =o.order_id
WHERE o.order_status <>'Cancelled'
GROUP BY value_band

SELECT 
	CASE	
		WHEN revenue< 5000 THEN '1-Small(<5k)'
		WHEN revenue>=5000 AND revenue<25000 THEN '2-Medium(5K-25K)'
	    ELSE '3-Large(25k+)'
	END AS value_band,
	COUNT(*) AS orders,
	ROUND(SUM(revenue)) AS revenue,
	ROUND(AVG(revenue)) AS avg_order_value 
FROM(
SELECT 
	o.order_id, 
	ROUND(SUM(oi.quantity*oi.unit_price*(1-COALESCE(discount_pct,0)/100.0)),2) AS revenue
FROM order_items oi
JOIN orders o ON oi.order_id = o.order_id AND o.order_status <>'Cancelled'
GROUP BY o.order_id
)
GROUP BY value_band 
ORDER BY value_band

SELECT
	DATE_TRUNC('month',order_date) AS months,
	COUNT(*) AS total_orders ,
	COUNT(*) FILTER(WHERE order_status = 'Delivered')AS delivered,
	COUNT(*) FILTER(WHERE order_status = 'Returned') AS returned,
	COUNT(*) FILTER(WHERE order_status = 'Cancelled') AS cancelled,
	COUNT(*) FILTER(WHERE order_status = 'Placed' OR order_status ='Shipped') AS in_progress,
	ROUND(COUNT(*) FILTER(WHERE order_status = 'Cancelled') *100 / COUNT(*),1) AS cancel_pct
FROM orders 
GROUP BY 1
ORDER BY 1


