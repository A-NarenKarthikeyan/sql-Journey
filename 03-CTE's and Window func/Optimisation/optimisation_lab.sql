-- ============================================================
-- Dataset : Query optimisation lab (PostgreSQL)
-- Used for: Module 05 (EXPLAIN, indexes, sargability)
-- Table   : big_orders - 500,000 rows generated with generate_series
-- Notes   : fully deterministic (no random()), so row counts are
--           identical on every machine. Runtime and cost numbers in
--           EXPLAIN will differ by machine; the plan SHAPE should not.
-- ============================================================
DROP TABLE IF EXISTS big_orders;

CREATE TABLE big_orders AS
SELECT
    g::int                                                     AS order_id,
    (1 + (g * 7919) % 20000)::int                              AS customer_id,
    DATE '2024-01-01' + ((g * 31) % 900)::int                  AS order_date,
    (ARRAY['Delivered','Delivered','Delivered','Shipped','Cancelled','Returned'])[1 + (g % 6)::int] AS order_status,
    ROUND((100 + (g * 37) % 50000) / 10.0, 2)::numeric(10,2)   AS amount,
    'User' || (1 + (g * 7919) % 20000) || '@Example.com'       AS customer_email,
    REPEAT('x', 60)                                            AS notes
FROM generate_series(1::bigint, 500000::bigint) AS g;

ALTER TABLE big_orders ADD PRIMARY KEY (order_id);
ANALYZE big_orders;

-- sanity check: should return 500000
-- SELECT COUNT(*) FROM big_orders;
