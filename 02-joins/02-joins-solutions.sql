SELECT * FROM categories
SELECT * FROM products


SELECT
	c.city  AS city,
	COUNT( DISTINCT o.order_id) AS orders ,
	ROUND(SUM(oi.quantity * oi.unit_price * (1 - COALESCE(oi.discount_pct,0)/100.0) ),2) AS net_revenue 
FROM customers c 
JOIN orders o ON c.customer_id = o.customer_id AND o.order_status != 'Cancelled'
JOIN order_items oi  ON o.order_id = oi.order_id 
GROUP BY c.city
ORDER BY net_revenue DESC 



SELECT
	ca.category_name ,
	SUM(oi.quantity) as units,
	ROUND(SUM(oi.quantity * oi.unit_price * (1-COALESCE(oi.discount_pct,0)/100.)),2) AS net_revenue
FROM categories ca 
INNER JOIN  products p ON ca.category_id = p.category_id
INNER JOIN order_items oi ON p.product_id = oi.product_id
INNER JOIN orders o ON oi.order_id = o.order_id AND o.order_status <> 'Cancelled'
GROUP BY ca.category_name
ORDER BY net_revenue DESC 


SELECT
 	COALESCE(ca.category_name,'Uncategorised') AS category  ,
	SUM(oi.quantity) AS units,
	ROUND(SUM(oi.quantity * oi.unit_price * (1-COALESCE(oi.discount_pct,0)/100.)),2) AS net_revenue
FROM  
order_items oi 
INNER JOIN orders o ON o.order_id = oi.order_id AND o.order_status <> 'Cancelled'
INNER  JOIN products p ON oi.product_id = p.product_id 
LEFT JOIN categories ca ON p.category_id =  ca.category_id
GROUP BY  ca.category_name 
ORDER BY net_revenue DESC 


SELECT
	c.customer_id,
	c.full_name,
	c.city,
	COUNT(DISTINCT o.order_id) AS orders,
	ROUND(COALESCE(SUM(oi.quantity * oi.unit_price * ( 1- COALESCE(oi.discount_pct,0)/100.0)),0),2) AS net_spend
FROM 
customers c 
LEFT JOIN 
orders o ON c.customer_id = o.customer_id  AND o.order_status <> 'Cancelled'
LEFT JOIN order_items oi 
ON o.order_id = oi.order_id 
GROUP BY c.customer_id ,c.full_name,c.city
ORDER BY net_spend DESC  , c.customer_id


SELECT
	p.product_id,
	p.product_name ,
	COALESCE(SUM(oi.quantity),0) AS unit_sold
FROM products p
LEFT JOIN order_items  oi 
ON p.product_id  = oi.product_id 
LEFT JOIN orders o ON oi.order_id = o.order_id AND o.order_status <> 'Cancelled'
GROUP BY p.product_id,p.product_name HAVING COALESCE(SUM(oi.quantity),0) <10 
ORDER BY unit_sold , product_id




SELECT
	p.product_id,
	p.product_name ,
	COALESCE(SUM(CASE 
		WHEN o.order_id IS NOT NULL THEN oi.quantity END ),0) AS unit_sold
FROM products p
LEFT JOIN order_items  oi 
ON p.product_id  = oi.product_id 
LEFT JOIN orders o ON oi.order_id = o.order_id AND o.order_status <> 'Cancelled'
GROUP BY p.product_id,p.product_name HAVING COALESCE(SUM(CASE 
		WHEN o.order_id IS NOT NULL THEN oi.quantity END ),0) <10 
ORDER BY unit_sold , product_id

--Using Right join 
SELECT
	c.category_name ,
	COUNT(p.product_id) as products ,
	ROUND(AVG(p.unit_price),2)AS avg_price
FROM 
products  p 
RIGHT JOIN categories c ON p.category_id = c.category_id 
GROUP BY c.category_id, c.category_name
ORDER BY c.category_id 
--using left join 
SELECT
	c.category_name ,
	COUNT(p.product_id) as products ,
	ROUND(AVG(p.unit_price),2) AS avg_price
FROM 
categories c  
LEFT JOIN products  p ON c.category_id = p.category_id 
GROUP BY c.category_id, c.category_name
ORDER BY c.category_id 


SELECT
*,
	CASE 
		WHEN p.order_id =  o.order_id  AND o.order_status NOT IN ('Cancelled','Placed')  THEN 'Matched'
		WHEN  p.payment_id IS NULL AND o.order_status NOT IN ('Cancelled','Placed')THEN 'Unpaid Order'
		WHEN  o.order_id IS NULL AND o.order_status NOT IN ('Cancelled','Placed') THEN 'Orphan Payment'
	END AS recon_status 
		 FROM orders o FULL JOIN  payments p ON o.order_id = p.order_id 


SELECT
    CASE WHEN o.order_id  IS NULL THEN 'Orphan payment'
         WHEN pa.order_id IS NULL THEN 'Unpaid order'
         ELSE 'Matched'
    END                                         AS recon_status,
    COUNT(*)                                    AS records,
    ROUND(SUM(COALESCE(ot.order_total, 0)), 2)  AS order_value,
    ROUND(SUM(COALESCE(pa.paid, 0)), 2)         AS paid_value
FROM (
    SELECT order_id
    FROM orders
    WHERE order_status NOT IN ('Cancelled', 'Placed')
) o
FULL OUTER JOIN (
    SELECT order_id, SUM(amount) AS paid
    FROM payments
    GROUP BY order_id
) pa ON pa.order_id = o.order_id
LEFT JOIN (
    SELECT order_id,
           SUM(quantity * unit_price * (1 - COALESCE(discount_pct, 0) / 100.0)) AS order_total
    FROM order_items
    GROUP BY order_id
) ot ON ot.order_id = o.order_id
GROUP BY 1
ORDER BY 1;