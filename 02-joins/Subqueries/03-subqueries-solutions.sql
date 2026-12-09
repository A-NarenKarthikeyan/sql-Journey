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

SELECT
   COALESCE (payment_method,'Not captured') AS payment_method ,
  COUNT(order_id) AS orders ,
 ROUND(COUNT(order_id)*100.0 / SUM(COUNT(order_id)) OVER(),1) AS share_pct
FROM orders
GROUP BY payment_method
ORDER BY  3 DESC

SELECT 
	COUNT(*) AS total_lines,
	COUNT(*) FILTER (WHERE discount_pct IS NOT NULL) AS discount_recorded,
	COUNT(*) FILTER (WHERE discount_pct IS  NULL) AS discount_missing,
	ROUND(AVG(discount_pct),2) AS avg_ignoring_nulls,
	ROUND(AVG(COALESCE(discount_pct,0)),2) AS avg_nulls_as_zeros
FROM order_items

SELECT
	COALESCE(SPLIT_PART(LOWER(TRIM(email)),'@',2),'No email') AS email_domain,
	COUNT(*) AS customers
FROM customers
GROUP BY email_domain
ORDER BY  2 DESC

SELECT
	customer_id,
	full_name,
	LEFT(full_name,1) || LEFT(SPLIT_PART(full_name,' ',2),1) AS initials,
	LOWER(TRIM(email)) AS clean_email,
	LENGTH(email) AS raw_len,
	LENGTH(LOWER(TRIM(email))) AS clean_len
FROM customers

SELECT
	customer_id,
	phone,
	RIGHT(REGEXP_REPLACE(phone,'[^0-9]','','g'),10) AS clean_phone,
	CASE WHEN phone IS NULL THEN 'Missing'
		 WHEN LENGTH(phone) < 10 THEN 'Invalid'
		 ELSE 'Valid' 
	END AS customers
FROM customers

SELECT
	CASE WHEN phone IS NULL THEN 'Missing'
		 WHEN LENGTH(phone) < 10 THEN 'Invalid'
		 ELSE 'Valid' 
	END AS phone_status,
	COUNT(*) AS customers
FROM customers
GROUP BY 1

SELECT
	CASE 
		WHEN ship_date - order_date IS NULL THEN '4-Not shipped'
		WHEN ship_date - order_date >=6 THEN '3-Slow(6+ days)'
		WHEN ship_date - order_date >=3 THEN '2-Standard(3-5 days)'
		WHEN ship_date - order_date >=1 THEN '1-Fast (0-2 days)'
	END AS sla_bucket,
	COUNT(*) AS orders,
	ROUND(AVG(ship_date - order_date),2) AS avg_days
FROM orders
GROUP BY 1
ORDER BY 1

SELECT
	c.customer_id,
	c.full_name,
	MAX(o.order_date) AS last_order ,
	DATE '2026-09-30' - MAX(o.order_date) AS days_since_last_order,
	CASE 
		WHEN  MAX(o.order_date)  IS NULL THEN 'Never Ordered'
		WHEN DATE '2026-09-30' - MAX(o.order_date) > 90 THEN 'Lapsed'
		WHEN DATE '2026-09-30' - MAX(o.order_date) <=90 THEN 'At Risk'
		WHEN DATE '2026-09-30' - MAX(o.order_date)  <=30 THEN 'Active'
	END AS segment
FROM customers c LEFT JOIN orders o ON c.customer_id = o.customer_id AND o.order_status <> 'Cancelled'
GROUP BY 1 ,2
ORDER BY 3 DESC NULLS LAST

SELECT segment , count(*) AS customers
FROM (
SELECT
 	c.customer_id,
	c.full_name,
	MAX(o.order_date) AS last_order ,
	DATE '2026-09-30' - MAX(o.order_date) AS days_since_last_order,
	CASE 
		WHEN  MAX(o.order_date)  IS NULL THEN 'Never Ordered'
		WHEN DATE '2026-09-30' - MAX(o.order_date) > 90 THEN 'Lapsed'
		WHEN DATE '2026-09-30' - MAX(o.order_date) <=90 THEN 'At Risk'
		WHEN DATE '2026-09-30' - MAX(o.order_date)  <=30 THEN 'Active'
	END AS segment
FROM customers c LEFT JOIN orders o ON c.customer_id = o.customer_id AND o.order_status <> 'Cancelled'
GROUP BY 1 ,2
ORDER BY 3 DESC NULLS LAST
) s 
GROUP BY segment
ORDER BY 2 DESC

SELECT
    DATE_TRUNC('month', f.first_order)::date AS month,
    COUNT(*)                                 AS new_customers
FROM (
    SELECT customer_id, MIN(order_date) AS first_order
    FROM orders
    WHERE order_status <> 'Cancelled'
    GROUP BY customer_id
) f
GROUP BY DATE_TRUNC('month', f.first_order)
ORDER BY 1;