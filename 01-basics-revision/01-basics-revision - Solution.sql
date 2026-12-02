
DROP TABLE IF EXISTS orders;

CREATE TABLE orders (
    order_id        INT PRIMARY KEY,
    order_date      DATE          NOT NULL,
    customer_id     INT           NOT NULL,
    customer_name   VARCHAR(50)   NOT NULL,
    city            VARCHAR(30)   NOT NULL,
    segment         VARCHAR(20)   NOT NULL,   -- Consumer / Corporate / Home Office
    product_name    VARCHAR(60)   NOT NULL,
    category        VARCHAR(20)   NOT NULL,
    quantity        INT           NOT NULL,
    unit_price      NUMERIC(10,2) NOT NULL,
    discount_pct    INT,                      -- NULL = not recorded
    payment_method  VARCHAR(20),              -- NULL = not recorded
    order_status    VARCHAR(15)   NOT NULL,   -- Delivered / Shipped / Cancelled / Returned
    ship_days       INT,                      -- NULL for cancelled orders
    sales_rep       VARCHAR(20)               -- NULL = unassigned
);

SELECT * FROM orders ; 

SELECT
	DISTINCT city ,
	segment
FROM orders 
ORDER BY city , segment 

SELECT
	order_id ,
	customer_name ,
	product_name ,
	(quantity * unit_price)  as gross_value
FROM orders 
where order_status <> 'Cancelled'
ORDER BY gross_value DESC ,order_id LIMIT 5

SELECT
	order_id, customer_name, category, order_status, ship_days
FROM orders 
WHERE category <> 'Stationery' AND ship_days >= 6
ORDER BY ship_days DESC, order_id

SELECT 
	order_id ,
	order_status ,
	discount_pct 
FROM orders 
WHERE order_status IN ('Cancelled','Returned') AND discount_pct >0

SELECT
	order_id
FROM orders
WHERE payment_method IS NULL OR sales_rep IS NULL

SELECT
	order_id,order_date ,city,product_name ,quantity 
FROM orders 
WHERE (order_date BETWEEN '2026-04-1' AND '2026-06-30') AND product_name ILIKE  ANY (ARRAY['%desk%','%chair%','%shelf%'])
	AND city IN ('Chennai','Bengaluru','Hydrabad')

SELECT
	customer_name,
	COUNT(order_id)    AS Orders
FROM orders
WHERE customer_name LIKE 'A%' OR customer_name LIKE '% S%'
GROUP BY customer_name 
ORDER BY customer_name 


SELECT
	COUNT(order_id) FILTER(WHERE order_status = 'Delivered') as total_orders,
	COUNT(order_id) FILTER(WHERE order_status = 'Delivered' AND discount_pct >0.0) AS orders_with_discount,
	SUM(quantity) FILTER(WHERE order_status = 'Delivered') AS total_units,
	SUM(quantity*unit_price) FILTER(WHERE order_status = 'Delivered') AS gross_revenue,
	SUM(quantity * unit_price * ( 1 - COALESCE(discount_pct,0)/100.0)) FILTER(WHERE order_status = 'Delivered') AS net_revenue,
	AVG(quantity * unit_price * ( 1 - COALESCE(discount_pct,0)/100.0)) FILTER(WHERE order_status = 'Delivered') AS avg_net_order,
	MIN(ship_days) FILTER(WHERE order_status = 'Delivered') AS fastest,
	MAX(ship_days) FILTER(WHERE order_status = 'Delivered') AS slowest
FROM orders
WHERE order_status ='Delivered'

SELECT
    COUNT(order_id) AS total_orders,
    COUNT(order_id) FILTER (WHERE discount_pct > 0) AS orders_with_discount,
    SUM(quantity) AS total_units,
    SUM(quantity * unit_price) AS gross_revenue,
    ROUND(
        SUM(quantity * unit_price * (1 - COALESCE(discount_pct, 0) / 100.0)), 
    2) AS net_revenue,
    ROUND(
        AVG(quantity * unit_price * (1 - COALESCE(discount_pct, 0) / 100.0)), 
    2) AS avg_net_order,
    MIN(ship_days) AS fastest,
    MAX(ship_days) AS slowest
FROM orders
WHERE order_status = 'Delivered';

SELECT
	COUNT(order_id ) FILTER( WHERE order_status IN ('Cancelled','Returned')) AS CR,
	COUNT(order_id) AS total_orders ,
	ROUND(COUNT(order_id ) FILTER( WHERE order_status IN ('Cancelled','Returned'))*100.0 / COUNT(order_id),1) as cancell_pct
FROM orders 

SELECT
	customer_name ,
	COUNT(order_id ) AS total_orders ,
	ROUND( 
	 AVG( quantity * unit_price * ( 1- COALESCE(discount_pct,0)/100.0)),2
	 ) AS avg_net
FROM orders 
WHERE order_status IN ('Delivered','Shipped' )
GROUP BY customer_name HAVING COUNT(order_id ) >=4
ORDER BY avg_net DESC 

SELECT
	 DISTINCT (COALESCE(sales_rep,'Unassigned')) AS rep ,
	 COUNT(*) AS orders ,
	 COUNT(*) FILTER(WHERE order_status IN ('Cancelled','Returned')) AS lost_orders, 
	ROUND( COALESCE( NULLIF(COUNT(*) FILTER(WHERE order_status IN ('Cancelled','Returned'))*100.0,0) / COUNT(*) ,0.0),1) AS lost_pct,
	ROUND(SUM(quantity * unit_price * (1 - COALESCE(discount_pct,0)/100.0)) FILTER(WHERE order_status = 'Delivered'),2) AS delivered_net
FROM orders
GROUP BY (COALESCE(sales_rep,'Unassigned')) HAVING  COUNT(*) > 5  
ORDER BY delivered_net DESC 


