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

SELECT  * FROM employees LIMIT 10 ;

SELECT
	e1.emp_name AS employee,
	e1.job_title ,
	COALESCE(e2.emp_name,'No manager') AS manager,
	e2.job_title as manager_title
FROM employees e1 LEFT JOIN employees e2 ON e1.manager_id  = e2.emp_id


SELECT * from Customers 

SELECT
	c1.full_name as referrer,
	c1.city AS referrer_city ,
	c2.full_name as referred,
	c2.city as referred_city
FROM customers c1 JOIN customers c2 ON c1.customer_id = c2.referred_by
WHERE c1.city != c2.city
ORDER BY c1.full_name


SELECT
	c2.full_name AS referrer ,
	COUNT(*) as customers_reffered
FROM customers c1 join customers c2 on c2.customer_id = c1.referred_by
group by c2.full_name HAVING count(*) >=2
order by customers_reffered DESC


SELECT
	c.customer_id,
	c.full_name,
	c.city
FROM customers c LEFT JOIN orders o ON c.customer_id = o.customer_id 
WHERE o.order_id IS NULL
ORDER BY c.customer_id

SELECT * FROM employees LIMIT 10 ;

SELECT DISTINCT referred_by , customer_id FROM customers 
SELECT DISTINCT customer_id FROM customers

SELECT
	C1.customer_id ,
	C1.full_name
FROM customers C1  LEFT JOIN (SELECT  DISTINCT referred_by , customer_id FROM customers )C2 ON C1.customer_id = C2.customer_id
WHERE C1.customer_id NOT IN 

SELECT
	C1.customer_id ,
	C1.full_name
FROM customers C1 LEFT JOIN customers C2 ON C2.referred_by = C1.customer_id
WHERE C2.customer_id IS NULL

SELECT
	 c.customer_id,
	 c.full_name,
	 c.city,
	MAX(o.order_date) AS last_h1_order
FROM customers c JOIN orders o ON c.customer_id =o.customer_id AND o.order_status <> 'Cancelled'  AND o.order_date BETWEEN '2026-01-01' AND '2026-06-30'
LEFT JOIN orders o2 ON o2.customer_id = c.customer_id 
AND  o2.order_date BETWEEN '2026-07-01' AND '2026-09-30' AND o2.order_status <>'Cancelled'
WHERE o2.customer_id IS NULL 
GROUP BY c.customer_id,c.full_name, c.city
ORDER BY last_h1_order DESC ,c.customer_id

SELECT 
	e1.emp_name AS rep,
	e2.emp_name AS manager,
	COUNT(DISTINCT oi.order_id) AS orders ,
	ROUND(COALESCE(SUM(oi.quantity * oi.unit_price * (1-COALESCE(oi.discount_pct,0)/100.0)),0.0),2) AS net_revenue
FROM employees e1 JOIN employees e2 ON e1.manager_id = e2.emp_id AND e1.job_title = 'Sales Executive' 
LEFT JOIN orders o ON o.sales_rep_id = e1.emp_id AND o.order_status NOT IN('Cancelled','Returned')
LEFT JOIN order_items oi ON oi.order_id = o.order_id
GROUP BY 1 ,2 
ORDER BY orders DESC

SELECT
    c.full_name,
    ROUND(r.revenue, 2)                          AS revenue,
    ROUND(COALESCE(p.paid, 0), 2)                AS paid,
    ROUND(r.revenue - COALESCE(p.paid, 0), 2)    AS outstanding
FROM customers c
JOIN (
    SELECT o.customer_id,
           SUM(oi.quantity * oi.unit_price * (1 - COALESCE(oi.discount_pct, 0) / 100.0)) AS revenue
    FROM orders o
    JOIN order_items oi ON oi.order_id = o.order_id
    WHERE o.order_status = 'Delivered'
    GROUP BY o.customer_id
) r ON r.customer_id = c.customer_id
LEFT JOIN (
    SELECT o.customer_id, SUM(pa.amount) AS paid
    FROM orders o
    JOIN payments pa ON pa.order_id = o.order_id
    WHERE o.order_status = 'Delivered'
    GROUP BY o.customer_id
) p ON p.customer_id = c.customer_id
WHERE r.revenue - COALESCE(p.paid, 0) > 0
ORDER BY outstanding DESC, c.full_name;