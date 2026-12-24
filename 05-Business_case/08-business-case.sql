--COHORT ANALYSIS 
-- inital cohort 
SELECT
	customer_id ,
	DATE_TRUNC('month',MIN(order_date)) :: DATE as cohort_month 
FROM orders
WHERE order_status <>'Cancelled'
GROUP BY customer_id
ORDER BY cohort_month
-- every active month by customer

SELECT
	DISTINCT customer_id,
	DATE_TRUNC('months',order_date)::DATE AS acitve_month
FROM orders
WHERE order_status <>'Cancelled'
------------
WITH first_month AS (
SELECT
	customer_id ,
	DATE_TRUNC('month',MIN(order_date)) :: DATE as cohort_month 
FROM orders
WHERE order_status <>'Cancelled'
GROUP BY customer_id
ORDER BY cohort_month
),
active_month AS (
SELECT
	DISTINCT customer_id,
	DATE_TRUNC('months',order_date)::DATE AS active_month
FROM orders
WHERE order_status <>'Cancelled'
)
SELECT
	(EXTRACT(YEAR  FROM a.active_month) - EXTRACT(YEAR  FROM f.cohort_month)) * 12
+ (EXTRACT(MONTH FROM a.active_month) - EXTRACT(MONTH FROM f.cohort_month)) AS month_number
FROM first_month f JOIN active_month a ON f.customer_id = a.customer_id
ORDER BY 1
---------------
WITH first_order AS (
    SELECT customer_id,
           DATE_TRUNC('month', MIN(order_date))::date AS cohort_month
    FROM orders
    WHERE order_status <> 'Cancelled'
    GROUP BY customer_id
),
activity AS (
    SELECT DISTINCT customer_id,
           DATE_TRUNC('month', order_date)::date AS active_month
    FROM orders
    WHERE order_status <> 'Cancelled'
),
cohort_size AS (
    SELECT cohort_month, COUNT(*) AS cohort_size
    FROM first_order
    GROUP BY cohort_month
),
joined AS (
    SELECT f.customer_id, f.cohort_month,
           ((EXTRACT(YEAR  FROM a.active_month) - EXTRACT(YEAR  FROM f.cohort_month)) * 12
          + (EXTRACT(MONTH FROM a.active_month) - EXTRACT(MONTH FROM f.cohort_month)))::int AS month_number
    FROM first_order f
    JOIN activity a ON a.customer_id = f.customer_id
)
SELECT j.cohort_month, s.cohort_size, j.month_number,
       COUNT(DISTINCT j.customer_id) AS active_customers,
       ROUND(100.0 * COUNT(DISTINCT j.customer_id) / s.cohort_size, 1) AS retention_pct
FROM joined j
JOIN cohort_size s ON s.cohort_month = j.cohort_month
GROUP BY j.cohort_month, s.cohort_size, j.month_number
ORDER BY j.cohort_month, j.month_number;

WITH first_order AS (
    SELECT customer_id,d
           DATE_TRUNC('month', MIN(order_date))::date AS cohort_month
    FROM orders
    WHERE order_status <> 'Cancelled'
    GROUP BY customer_id
),
activity AS (
    SELECT DISTINCT customer_id,
           DATE_TRUNC('month', order_date)::date AS active_month
    FROM orders
    WHERE order_status <> 'Cancelled'
),
cohort_size AS (
    SELECT cohort_month, COUNT(*) AS cohort_size
    FROM first_order
    GROUP BY cohort_month
),
joined AS (
    SELECT f.customer_id, f.cohort_month,
           ((EXTRACT(YEAR  FROM a.active_month) - EXTRACT(YEAR  FROM f.cohort_month)) * 12
          + (EXTRACT(MONTH FROM a.active_month) - EXTRACT(MONTH FROM f.cohort_month)))::int AS month_number
    FROM first_order f
    JOIN activity a ON a.customer_id = f.customer_id
)
SELECT cohort_month,
       COUNT(DISTINCT customer_id) FILTER (WHERE month_number = 0) AS m0,
       COUNT(DISTINCT customer_id) FILTER (WHERE month_number = 1) AS m1,
       COUNT(DISTINCT customer_id) FILTER (WHERE month_number = 2) AS m2,
       COUNT(DISTINCT customer_id) FILTER (WHERE month_number = 3) AS m3
FROM joined
GROUP BY cohort_month
ORDER BY cohort_month;

----------------------------------------------------
WITH order_counts AS(
SELECT
	customer_id ,
	COUNT(*) AS n_orders
FROM orders
WHERE order_status <> 'Cancelled'
GROUP BY customer_id
)
SELECT
	COUNT(*) AS customers ,
	COUNT(*) FILTER (WHERE n_orders >=2) AS repeat_customer,
	ROUND(100.0*COUNT(*) FILTER (WHERE n_orders >=2)/COUNT(*),1) AS repeat_rate_pct
FROM order_counts

WITH numbered AS (
SELECT
	customer_id ,
	order_date ,
	ROW_NUMBER() OVER(PARTITION BY customer_id ORDER BY order_date,order_id ) AS rn
FROM orders 
WHERE order_status <> 'Cancelled'
),
days AS (
SELECT
	f.customer_id ,
	s.order_date - f.order_date AS days_to_second_order
FROM numbered f JOIN numbered s ON f.customer_id = s.customer_id AND f.rn= 1 AND s.rn =2 )
SELECT
	COUNT(customer_id) AS customer_with_second_order,
	COUNT(*)FILTER(WHERE days_to_second_order <= 30 ) AS within_30_days ,
	ROUND(AVG(days_to_second_order),1) AS avg_days_to_second
FROM days
---------------------------------------------------------------------------------------------
SELECT * FROM web_events LIMIT 10

WITH records AS (
SELECT
	COUNT(DISTINCT CASE WHEN event_type ='page_view' THEN  user_id END )  AS page_view,
	COUNT(DISTINCT CASE WHEN event_type ='add_to_cart' THEN  user_id END ) AS add_to_cart,
	COUNT(DISTINCT CASE WHEN event_type ='begin_checkout' THEN  user_id END ) AS begin_checkout,
	COUNT(DISTINCT CASE WHEN event_type ='purchase' THEN  user_id END ) AS purchase 
FROM web_events
),
steps AS (
SELECT	1  AS step_no, 'Page_view'  AS step , page_view AS users
FROM records
UNION ALL 
SELECT	2  AS step_no, 'add_to_cart'  AS step , add_to_cart AS users
FROM records
UNION ALL
SELECT	3  AS step_no, 'begin_checkout'  AS step , begin_checkout AS users
FROM records
UNION ALL
SELECT	4  AS step_no, 'purchase'  AS step , purchase AS users
FROM records)
SELECT
	*,
	ROUND(100.0*users/FIRST_VALUE(users)OVER(ORDER BY step_no),1) AS pct_of_first_value,
	ROUND(100.0 * users / LAG(users)         OVER (ORDER BY step_no), 1) AS pct_of_previous_step
FROM steps
----------------------------------------------------------------------------------------
WITH gaps AS (
SELECT
	user_id,
	event_id,
	event_ts,
	LAG(event_ts)OVER( PARTITION BY user_id ORDER BY  event_ts,event_id) AS prev_ts,
	event_ts - LAG(event_ts)OVER( PARTITION BY user_id ORDER BY  event_ts,event_id) AS gap
FROM web_events
),
flags AS (
SELECT 
	* ,
	CASE WHEN gap > INTERVAL'30 minutes' THEN 1
		 WHEN gap IS NULL THEN 1
		 ELSE 0
	END AS new_session
FROM gaps
ORDER BY user_id, event_ts, event_id
),
datas AS (
SELECT
	user_id ,
	event_id,
	event_ts,
	new_session,
	SUM(new_session) OVER(PARTITION BY user_id ORDER BY event_ts,event_id ) AS session_no
FROM flags)
SELECT
	user_id,
	MAX(session_no) AS sessions,
	COUNT(event_id) AS events
FROM datas 
GROUP BY 1
ORDER BY sessions DESC ,user_id
LIMIT 5
------------------------------------------------------------------------------------------------------
WITH gaps AS (
SELECT
	user_id,
	event_id,
	event_ts,
	LAG(event_ts)OVER( PARTITION BY user_id ORDER BY  event_ts,event_id) AS prev_ts,
	event_ts - LAG(event_ts)OVER( PARTITION BY user_id ORDER BY  event_ts,event_id) AS gap
FROM web_events
),
flags AS (
SELECT 
	* ,
	CASE WHEN gap > INTERVAL'30 minutes' THEN 1
		 WHEN gap IS NULL THEN 1
		 ELSE 0
	END AS new_session
FROM gaps
ORDER BY user_id, event_ts, event_id
),
datas AS (
SELECT
	user_id ,
	event_id,
	event_ts,
	new_session,
	SUM(new_session) OVER(PARTITION BY user_id ORDER BY event_ts,event_id ) AS session_no
FROM flags)
,sessions AS (
SELECT
	user_id,
	session_no,
	COUNT(event_id) AS events ,
	EXTRACT (EPOCH FROM (MAX(event_ts) -MIN(event_ts))) /60 AS minutes
FROM datas
GROUP BY user_id,session_no
)
SELECT 
	COUNT(*) AS sessions ,
	ROUND(AVG(events),2) AS avg_events_per_session,
	ROUND(AVG(minutes),1) AS avg_minutes,
	COUNT(*) FILTER ( WHERE events = 1) AS single_event_session
FROM sessions ;

-----------------------------------------------------------------------------------------------------------------------------
WITH gaps AS (
SELECT
	user_id,
	event_id,
	event_ts,
	event_type,
	LAG(event_ts)OVER( PARTITION BY user_id ORDER BY  event_ts,event_id) AS prev_ts,
	event_ts - LAG(event_ts)OVER( PARTITION BY user_id ORDER BY  event_ts,event_id) AS gap
FROM web_events
),
flags AS (
SELECT 
	* ,
	CASE WHEN gap > INTERVAL'30 minutes' THEN 1
		 WHEN gap IS NULL THEN 1
		 ELSE 0
	END AS new_session
FROM gaps
ORDER BY user_id, event_ts, event_id
),
datas AS (
SELECT
	user_id ,
	event_id,
	event_ts,
	event_type,
	new_session,
	SUM(new_session) OVER(PARTITION BY user_id ORDER BY event_ts,event_id ) AS session_no
FROM flags)
,sessions AS (
SELECT
	user_id,
	session_no,
	COUNT(event_id) AS events ,
	EXTRACT (EPOCH FROM (MAX(event_ts) -MIN(event_ts))) /60 AS minutes,
	BOOL_OR(event_type ='add_to_cart') AS has_cart,
	BOOL_OR(event_type ='begin_checkout') AS has_checkout,
	BOOL_OR(event_type ='purchase') AS has_purchase
FROM datas
GROUP BY user_id,session_no
) , funnel AS (
SELECT
	COUNT(*) AS sessions,
	COUNT(*) FILTER(WHERE has_cart) AS with_cart,
	COUNT(*) FILTER(WHERE has_checkout) AS with_checkout,
	COUNT(*) FILTER(WHERE has_purchase) AS with_purchase
FROM sessions 
)
SELECT
	sessions,
    with_cart,
    with_checkout,
    with_purchase,
	ROUND(100.0* with_cart / NULLIF(sessions,0),1)  AS cart_rate_pct,
	ROUND(100.0* with_purchase / NULLIF(sessions,0),1)  AS conversion_pct,
	ROUND(100.0* with_purchase / NULLIF(with_checkout,0),1)  AS checkout_completion_pct
FROM funnel
---------------------------------------------------------------------------
WITH gaps AS (
SELECT
	user_id,
	event_id,
	event_ts,
	event_type,
	LAG(event_ts)OVER( PARTITION BY user_id ORDER BY  event_ts,event_id) AS prev_ts,
	event_ts - LAG(event_ts)OVER( PARTITION BY user_id ORDER BY  event_ts,event_id) AS gap
FROM web_events
),
flags AS (
SELECT 
	* ,
	CASE WHEN gap > INTERVAL'30 minutes' THEN 1
		 WHEN gap IS NULL THEN 1
		 ELSE 0
	END AS new_session
FROM gaps
ORDER BY user_id, event_ts, event_id
),
datas AS (
SELECT
	user_id ,
	event_id,
	event_ts,
	event_type,
	new_session,
	SUM(new_session) OVER(PARTITION BY user_id ORDER BY event_ts,event_id ) AS session_no
FROM flags)
,sessions AS (
SELECT
	user_id,
	session_no,
	COUNT(event_id) AS events ,
	EXTRACT (EPOCH FROM (MAX(event_ts) -MIN(event_ts))) /60 AS minutes,
	BOOL_OR(event_type ='add_to_cart') AS has_cart,
	BOOL_OR(event_type ='begin_checkout') AS has_checkout,
	BOOL_OR(event_type ='purchase') AS has_purchase,
	MIN(event_ts) FILTER(WHERE event_type = 'page_view') AS first_view ,
	MIN(event_ts) FILTER(WHERE event_type ='purchase') AS purchase_at
FROM datas
GROUP BY user_id,session_no
) 
,buyers AS (
SELECT
	EXTRACT (EPOCH FROM (purchase_at - first_view)) / 60 AS mins
FROM sessions 
WHERE has_purchase
)
SELECT
	COUNT(*) AS purchasing_session,
	ROUND(AVG(mins),2) AS  avg_minutes_to_purchase,
	ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY mins) :: NUMERIC,2) AS median_minutes
FROM buyers
---------------------------------------------------------------------------	
WITH days AS (
SELECT 
	user_id ,
	event_ts :: DATE AS active_day
FROM web_events 
GROUP BY user_id ,event_ts::DATE
),islands AS (
SELECT
	user_id, active_day ,
	active_day - ROW_NUMBER() OVER(PARTITION BY user_id ORDER BY active_day) ::INT AS grp
FROM days
)
SELECT
	user_id,
	COUNT(*) AS streak_days ,
	MIN(active_day) AS streak_start,
	MAX(active_day) AS streak_end 
FROM islands 
GROUP BY user_id,grp
ORDER BY streak_days DESC ,user_id, streak_start
LIMIT 5
---------------------------------------------------------------------------
WITH days AS (
SELECT 
	user_id ,
	event_ts :: DATE AS active_day
FROM web_events 
GROUP BY user_id ,event_ts::DATE
),islands AS (
SELECT
	user_id, active_day ,
	active_day - ROW_NUMBER() OVER(PARTITION BY user_id ORDER BY active_day) ::INT AS grp
FROM days
),streak_count AS (
SELECT
	user_id,
	COUNT(*) AS streak_days ,
	MIN(active_day) AS streak_start,
	MAX(active_day) AS streak_end 
FROM islands 
GROUP BY user_id,grp
),
per_user AS (
SELECT 
		user_id,
		MAX(streak_days) AS longest 
FROM streak_count
GROUP BY user_id
)
SELECT
	longest ,
	COUNT(*) AS users 
FROM per_user
GROUP BY longest
ORDER BY longest DESC 
----------------------------------------------------------------------
WITH metrics AS (
SELECT
	c.customer_id,
	c.full_name,
	DATE '2026-09-30' - MAX(o.order_date) AS recency_days,
	COUNT(DISTINCT o.order_id) AS frequency ,
	ROUND(SUM(oi.quantity * oi.unit_price * (1-COALESCE(oi.discount_pct,0)/100.0)),1) AS revenue
FROM customers c JOIN orders o ON c.customer_id =o.customer_id AND o.order_status <> 'Cancelled'
JOIN order_items oi ON o.order_id = oi.order_id 
GROUP BY c.	customer_id,c.full_name
),scores AS (
SELECT 
	full_name,
	recency_days,
	frequency,
	revenue AS monetary,
	NTILE(3) OVER(ORDER BY recency_days DESC , customer_id) AS r_score,
	NTILE(3) OVER(ORDER BY frequency  ,customer_id) AS f_score,
	NTILE(3) OVER(ORDER BY revenue  ,customer_id) AS m_score
FROM metrics
)
SELECT
	 *,
	 CASE 
	 	WHEN r_score + f_score +m_score >= 8 THEN 'Champoin'
		WHEN r_score + f_score +m_score >= 6 THEN 'Loyal'
		WHEN r_score + f_score +m_score >=4 THEN 'Needs Attention'
		ELSE 'At Risk'
	END AS segment
FROM scores
ORDER BY r_score + f_score +m_score DESC,monetary DESC ,full_name
-----------------------------------------------------------------------------------
WITH prod AS (
SELECT
	a.order_id ,
	pa.product_name AS pa,
	pb.product_name AS pb,
	a.product_id AS product_a_id,
	b.product_id AS product_b_id
FROM order_items a JOIN order_items b ON a.order_id = b.order_id AND a.product_id < b.product_id 
JOIN orders o ON o.order_id =a.order_id 
JOIN products pa ON pa.product_id = a.product_id 
JOIN products pb ON pb.product_id = b.product_id
WHERE o.order_status <>'Cancelled'
ORDER BY a.order_id ,product_a_id, product_b_id)
SELECT
	pa AS product_a ,
	pb AS product_b ,
	COUNT(DISTINCT order_id) AS orders_together
FROM prod
GROUP BY product_a , product_b HAVING COUNT(DISTINCT order_id) >= 3
ORDER BY orders_together DESC, product_a,product_b
-----------------------------------------------------------------------------
WITH order_categories AS (
    
    SELECT DISTINCT
        o.order_id,
        COALESCE(c.category_name, 'Uncategorised') AS category
    FROM orders o
    JOIN order_items oi    ON oi.order_id = o.order_id
    JOIN products p        ON p.product_id = oi.product_id
    LEFT JOIN categories c ON c.category_id = p.category_id
    WHERE o.order_status <> 'Cancelled'
)
SELECT
    a.category AS category_a,
    b.category AS category_b,
    COUNT(*)   AS orders_together
FROM order_categories a
JOIN order_categories b
  ON a.order_id = b.order_id
 AND a.category < b.category
GROUP BY a.category, b.category
ORDER BY orders_together DESC, category_a, category_b
LIMIT 6
---------------------------------------------------------------------------------------------------
SELECT * from daily_sales LIMIT 10 
WITH rolling AS (
SELECT
    sale_date,
    revenue,
    SUM(revenue) OVER (ORDER BY sale_date
        RANGE BETWEEN INTERVAL '29 days' PRECEDING AND CURRENT ROW) AS rolling_30d,
    COUNT(*) OVER (ORDER BY sale_date
        RANGE BETWEEN INTERVAL '29 days' PRECEDING AND CURRENT ROW) AS days_in_window
FROM daily_sales
WHERE channel = 'Online'
),
complete AS (
    SELECT sale_date, rolling_30d
    FROM rolling
    WHERE days_in_window = 30
)
SELECT
    cur.sale_date,
    cur.rolling_30d,
    prev.rolling_30d AS rolling_30d_prev,
    ROUND(100.0 * (cur.rolling_30d - prev.rolling_30d)
          / NULLIF(prev.rolling_30d, 0), 1) AS growth_pct
FROM complete cur
JOIN complete prev ON prev.sale_date = cur.sale_date - INTERVAL '30 days'
WHERE cur.sale_date BETWEEN DATE '2026-09-26' AND DATE '2026-09-30'
ORDER BY cur.sale_date;
-----------------------------------------------------------------------------------------------
WITH weekly AS (
    SELECT
        DATE_TRUNC('week', event_ts)::date AS week_start,
        COUNT(DISTINCT user_id)            AS active_users
    FROM web_events
    GROUP BY 1
)
SELECT
    week_start,
    active_users,
    LAG(active_users) OVER (ORDER BY week_start) AS prev_week,
    ROUND(100.0 * (active_users - LAG(active_users) OVER (ORDER BY week_start))
          / NULLIF(LAG(active_users) OVER (ORDER BY week_start), 0), 1) AS wow_change_pct
FROM weekly
ORDER BY week_start;
-----------------------------------------------------------------------------------------------------------------------
WITH days AS (
    SELECT DISTINCT user_id, event_ts::date AS active_day
    FROM web_events
),
previous AS (
    SELECT
        user_id,
        active_day,
        LAG(active_day) OVER (PARTITION BY user_id ORDER BY active_day) AS prev_day
    FROM days
)
SELECT
    user_id,
    prev_day              AS last_active_before,
    active_day            AS returned_on,
    active_day - prev_day AS days_away
FROM previous
WHERE active_day - prev_day >= 21
ORDER BY days_away DESC, user_id
LIMIT 6;