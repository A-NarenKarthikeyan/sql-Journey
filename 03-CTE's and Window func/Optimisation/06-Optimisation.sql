EXPLAIN  SELECT * FROM big_orders WHERE customer_id =4242

CREATE INDEX idx_big_orders_customer ON big_orders (customer_id);
ANALYZE big_orders;

-- slow: function wrapped around the column
SELECT order_id, amount FROM big_orders WHERE TO_CHAR(order_date, 'YYYY-MM') = '2025-03';

SELECT order_id, amount FROM big_orders
WHERE order_date >= DATE '2025-03-01' AND order_date < DATE '2025-04-01';

SELECT order_id, amount FROM big_orders WHERE LOWER(customer_email) = 'user4242@example.com';

CREATE INDEX idx_big_orders_lower_email ON big_orders (LOWER(customer_email));
ANALYZE big_orders;

CREATE INDEX idx_big_orders_cust_date ON big_orders (customer_id, order_date);
VACUUM ANALYZE big_orders;

SELECT customer_id, order_date FROM big_orders WHERE customer_id = 4242;   -- 1
SELECT * FROM big_orders WHERE customer_id = 4242;                          -- 2


DROP INDEX IF EXISTS idx_big_orders_customer;
DROP INDEX IF EXISTS idx_big_orders_date;
DROP INDEX IF EXISTS idx_big_orders_lower_email;
DROP INDEX IF EXISTS idx_big_orders_cust_date;