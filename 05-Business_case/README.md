# Module 07 (Part B): Analytics Patterns

**Cohorts, retention, funnels, sessionisation, gaps and islands, RFM segmentation, basket analysis, rolling metrics and weekly actives.** These are the patterns that product and business analyst interviews are built on. Every query and expected output on this sheet was run on **PostgreSQL 16**.

> Rules of this sheet: write your own query first, compare with the expected output, then open the *Key insight*. For "as of" questions use the fixed reference date `2026-09-30`, never `CURRENT_DATE`.

## 1. Setup
```bash
createdb sql_practice            # skip if it already exists
psql -d sql_practice -f ../datasets/shopsphere_retail.sql          # all questions need it (web_events points to customers)
psql -d sql_practice -f ../datasets/shopsphere_daily_sales.sql     # Q10
psql -d sql_practice -f ../datasets/shopsphere_events.sql          # Q3 to Q7, Q11, Q12
```
`web_events` has **1,147 rows**: `event_id, user_id, event_type, product_id, event_ts` for the 20 customers from 1 Jul to 30 Sep 2026. Event types are `page_view`, `add_to_cart`, `begin_checkout` and `purchase`. There is **no session id** on purpose: you will derive sessions yourself.

### Data model
```
categories ─< products ─< order_items >─ orders >─ customers (self: referred_by)
                  │                         │          │
                  └──── returns ────────────┘          └─< web_events (Module 07: user_id = customer_id)
employees (self: manager_id) ─< orders.sales_rep_id
payments  (external gateway feed; order_id has NO foreign key)
daily_sales (one row per day per channel, Jul-Sep 2026)
```

## 2. Syntax refresher (with expected output)

### The recipes behind the patterns
| Pattern | Recipe |
|---------|--------|
| **Cohort** | label each customer with the month of their first order; count how many are active N months later |
| **Retention** | active customers in month N / cohort size |
| **Funnel** | count distinct users (or sessions) that reached each step; divide by the previous step and by the first step |
| **Sessionisation** | flag a row as a new session when the gap from the previous event is over a limit, then take a running `SUM` of the flags |
| **Gaps and islands** | `date - ROW_NUMBER()` is constant inside a run of consecutive dates |
| **RFM** | score Recency, Frequency and Monetary value with `NTILE`, then combine the scores |
| **Basket analysis** | self join a line-item table on the same order with `a.product < b.product` |

### Sessionisation in miniature
A new session starts when the gap to the previous event is **more than** 30 minutes.
| ts | new_session | session_no |
|---|---|---|
| 2026-09-01T10:00:00 | 1 | 1 |
| 2026-09-01T10:20:00 | 0 | 1 |
| 2026-09-01T10:50:00 | 0 | 1 |
| 2026-09-01T11:21:00 | 1 | 2 |
| 2026-09-01T11:25:00 | 0 | 2 |

*(5 rows)*

The gap from 10:20 to 10:50 is exactly 30 minutes, so 10:50 **stays** in session 1. The gap to 11:21 is 31 minutes, so it starts session 2.

### Gaps and islands in miniature
| day | grp | streak_start | streak_days |
|---|---|---|---|
| 2026-09-01 | 2026-08-31 | 2026-09-01 | 3 |
| 2026-09-02 | 2026-08-31 | 2026-09-01 | 3 |
| 2026-09-03 | 2026-08-31 | 2026-09-01 | 3 |
| 2026-09-07 | 2026-09-03 | 2026-09-07 | 2 |
| 2026-09-08 | 2026-09-03 | 2026-09-07 | 2 |

*(5 rows)*

Consecutive days move up by one and so does the row number, so their difference stays constant. A gap changes the constant and starts a new island. De-duplicate the dates first (`SELECT DISTINCT user_id, ts::date`), or the row numbers will drift.

### Funnels: unpivot with UNION ALL
```sql
SELECT 1 AS step_no, 'page_view' AS step, COUNT(*) FILTER (WHERE viewed) AS users FROM u
UNION ALL SELECT 2, 'add_to_cart', COUNT(*) FILTER (WHERE carted) FROM u
```
Then `users / FIRST_VALUE(users) OVER (ORDER BY step_no)` gives the share of the first step and `users / LAG(users) OVER (ORDER BY step_no)` the share of the previous step.

## 3. Practice questions

### Q1. Cohort retention  *(Hard)*

**Scenario:** The retention team groups customers by the month of their first non-cancelled order and tracks how many order again later.

**Task:** (a) In long format show `cohort_month, cohort_size, month_number, active_customers, retention_pct` (1 decimal), where `month_number` is the number of months since the cohort month (0 = the first-order month). Only months in which the cohort had activity appear. (b) The same data as a matrix: `cohort_month, m0, m1, m2, m3` counting distinct active customers.

**Expected output (a) long format**

| cohort_month | cohort_size | month_number | active_customers | retention_pct |
|---|---|---|---|---|
| 2026-01-01 | 4 | 0 | 4 | 100.0 |
| 2026-01-01 | 4 | 1 | 3 | 75.0 |
| 2026-01-01 | 4 | 2 | 1 | 25.0 |
| 2026-01-01 | 4 | 3 | 1 | 25.0 |
| 2026-01-01 | 4 | 5 | 2 | 50.0 |
| 2026-01-01 | 4 | 6 | 2 | 50.0 |
| 2026-02-01 | 4 | 0 | 4 | 100.0 |
| 2026-02-01 | 4 | 1 | 1 | 25.0 |
| 2026-02-01 | 4 | 2 | 2 | 50.0 |
| 2026-02-01 | 4 | 3 | 1 | 25.0 |
| 2026-02-01 | 4 | 5 | 2 | 50.0 |
| 2026-02-01 | 4 | 6 | 2 | 50.0 |
| 2026-02-01 | 4 | 7 | 3 | 75.0 |
| 2026-03-01 | 3 | 0 | 3 | 100.0 |
| 2026-03-01 | 3 | 1 | 1 | 33.3 |
| 2026-03-01 | 3 | 3 | 2 | 66.7 |
| 2026-05-01 | 1 | 0 | 1 | 100.0 |
| 2026-06-01 | 1 | 0 | 1 | 100.0 |
| 2026-07-01 | 1 | 0 | 1 | 100.0 |
| 2026-07-01 | 1 | 1 | 1 | 100.0 |
| 2026-09-01 | 2 | 0 | 2 | 100.0 |

*(21 rows)*

**Expected output (b) matrix**

| cohort_month | m0 | m1 | m2 | m3 |
|---|---|---|---|---|
| 2026-01-01 | 4 | 3 | 1 | 1 |
| 2026-02-01 | 4 | 1 | 2 | 1 |
| 2026-03-01 | 3 | 1 | 0 | 2 |
| 2026-05-01 | 1 | 0 | 0 | 0 |
| 2026-06-01 | 1 | 0 | 0 | 0 |
| 2026-07-01 | 1 | 1 | 0 | 0 |
| 2026-09-01 | 2 | 0 | 0 | 0 |

*(7 rows)*

<details>
<summary>Hint</summary>

CTE 1: first-order month per customer (`DATE_TRUNC('month', MIN(order_date))`). CTE 2: distinct customer-month activity. Join them, compute the month difference from `AGE(...)`, and group. For (b) use `COUNT(DISTINCT customer_id) FILTER (WHERE month_number = k)`.
</details>

<details>
<summary>Key insight (open after solving)</summary>

Month 0 is always 100% by definition. The long format omits months with no activity (for example month 4 of the January cohort), which is why the matrix with `FILTER` is easier to read: it shows an honest zero. With cohorts of 1 to 4 customers these percentages jump around, so with real data you would look at far larger cohorts.
</details>


### Q2. Repeat purchase rate  *(Medium)*

**Scenario:** The CEO asks: do customers come back?

**Task:** (a) Among customers with at least one non-cancelled order, how many placed 2 or more? Show `customers, repeat_customers, repeat_rate_pct` (1 decimal). (b) For customers with a second order show `customers_with_second_order, within_30_days, avg_days_to_second` (1 decimal), where `within_30_days` counts second orders placed 30 days or fewer after the first.

**Expected output (a)**

| customers | repeat_customers | repeat_rate_pct |
|---|---|---|
| 16 | 13 | 81.3 |

*(1 rows)*

**Expected output (b)**

| customers_with_second_order | within_30_days | avg_days_to_second |
|---|---|---|
| 13 | 10 | 27.1 |

*(1 rows)*

<details>
<summary>Hint</summary>

(a) `COUNT(*)` per customer in a CTE, then `COUNT(*) FILTER (WHERE n >= 2)`. (b) `ROW_NUMBER()` per customer, then join order 1 to order 2 of the same customer.
</details>

<details>
<summary>Key insight (open after solving)</summary>

13 of 16 customers (81.3%) came back, and 10 of those 13 did so within a month. Order sequence numbers (`ROW_NUMBER`) make 'first order' and 'second order' easy to pick; the self join pairs them up.
</details>


### Q3. Purchase funnel by user  *(Medium)*

**Scenario:** Product wants to see where users drop out between viewing and buying.

**Task:** Count the distinct users who ever reached each step: `page_view`, `add_to_cart`, `begin_checkout`, `purchase`. Show `step_no, step, users, pct_of_first_step, pct_of_previous_step` (1 decimal; NULL for the first step's previous share), ordered by `step_no`.

**Expected output**

| step_no | step | users | pct_of_first_step | pct_of_previous_step |
|---|---|---|---|---|
| 1 | page_view | 20 | 100.0 | NULL |
| 2 | add_to_cart | 20 | 100.0 | 100.0 |
| 3 | begin_checkout | 19 | 95.0 | 95.0 |
| 4 | purchase | 16 | 80.0 | 84.2 |

*(4 rows)*

Raw events versus distinct users, for comparison:

| step | events | users |
|---|---|---|
| page_view | 812 | 20 |
| add_to_cart | 169 | 20 |
| begin_checkout | 100 | 19 |
| purchase | 66 | 16 |

*(4 rows)*

<details>
<summary>Hint</summary>

One row per user with `BOOL_OR(event_type = '...')` flags; then count each flag and stack the four counts with `UNION ALL`. `FIRST_VALUE` and `LAG` give the two percentages.
</details>

<details>
<summary>Key insight (open after solving)</summary>

A user-level funnel looks healthy (80% of users purchase at least once), but it hides how individual visits behave: Q5 shows only 18.4% of sessions convert. Always say which unit you are counting (users or sessions). This funnel counts anyone who did the step at any time, not strictly in order.
</details>


### Q4. Sessionisation  *(Hard)*

**Scenario:** Raw events have no session id. A new session starts after **more than 30 minutes** of inactivity by the same user.

**Task:** (a) Show the 5 users with the most sessions: `user_id, sessions, events` (ties by `user_id`). (b) Overall show `sessions, avg_events_per_session` (2 decimals), `avg_minutes` (average session duration from first to last event, 1 decimal) and `single_event_sessions`.

**Expected output (a)**

| user_id | sessions | events |
|---|---|---|
| 112 | 37 | 120 |
| 104 | 27 | 92 |
| 105 | 24 | 68 |
| 108 | 24 | 81 |
| 106 | 22 | 65 |

*(5 rows)*

**Expected output (b)**

| sessions | avg_events_per_session | avg_minutes | single_event_sessions |
|---|---|---|---|
| 359 | 3.19 | 13.5 | 37 |

*(1 rows)*

<details>
<summary>Hint</summary>

Step 1: `LAG(event_ts)` per user and a 0/1 `new_session` flag (NULL gap or gap over `INTERVAL '30 minutes'`). Step 2: running `SUM(new_session) OVER (PARTITION BY user_id ORDER BY event_ts, event_id)` gives the session number. Step 3: aggregate per `(user_id, session_no)`.
</details>

<details>
<summary>Key insight (open after solving)</summary>

The data includes 34 gaps of exactly 30 minutes (same session) and 15 of exactly 31 minutes (new session), so `>` versus `>=` changes your answer: always read the rule literally. Session numbers are only unique **within a user**, so group by both columns. This flag-and-running-sum idiom is the standard way to build sessions in SQL.
</details>


### Q5. Session conversion funnel  *(Hard)*

**Scenario:** Using the sessions from Q4, product wants the conversion funnel at session level.

**Task:** Show `sessions, with_cart, with_checkout, with_purchase, cart_rate_pct, conversion_pct, checkout_completion_pct` (1 decimal): the share of sessions with a cart, the share with a purchase, and purchases as a share of sessions that began checkout.

**Expected output**

| sessions | with_cart | with_checkout | with_purchase | cart_rate_pct | conversion_pct | checkout_completion_pct |
|---|---|---|---|---|---|---|
| 359 | 169 | 100 | 66 | 47.1 | 18.4 | 66.0 |

*(1 rows)*

<details>
<summary>Hint</summary>

Reuse the session CTEs, aggregate to one row per session with `BOOL_OR` flags, then count with `FILTER`. Use `NULLIF` on the checkout denominator.
</details>

<details>
<summary>Key insight (open after solving)</summary>

Only 18.4% of sessions end in a purchase, and one in three checkouts (34.0%) is abandoned. Compare with Q3: the same data tells a different story at user level and at session level. Both are valid; they answer different questions.
</details>


### Q6. Time to purchase  *(Hard)*

**Scenario:** Growth wants to know how long a buying session takes.

**Task:** For sessions that contain a purchase, show `purchasing_sessions, avg_minutes_to_purchase, median_minutes` (1 decimal), measuring from the session's **first page view** to its purchase.

**Expected output**

| purchasing_sessions | avg_minutes_to_purchase | median_minutes |
|---|---|---|
| 66 | 26.2 | 22.5 |

*(1 rows)*

<details>
<summary>Hint</summary>

Per session: `MIN(event_ts) FILTER (WHERE event_type = 'page_view')` and `MIN(event_ts) FILTER (WHERE event_type = 'purchase')`. Convert the interval with `EXTRACT(EPOCH FROM ...) / 60`.
</details>

<details>
<summary>Key insight (open after solving)</summary>

The mean (26.2 minutes) is above the median (22.5), a small right tail of slow buyers. Report both. `FILTER` inside `MIN` lets you pull two different event times out of the same group in one pass.
</details>


### Q7. Longest activity streaks (gaps and islands)  *(Hard)*

**Scenario:** The community team wants to reward users who are active on consecutive days.

**Task:** A user is active on a day if they have any event that day. (a) Show the 5 longest streaks of consecutive active days: `user_id, streak_days, streak_start, streak_end` (ties by `user_id`, then start date; a user can appear twice). (b) For each user's **longest** streak, how many users share each length? `longest, users`, longest first.

**Expected output (a)**

| user_id | streak_days | streak_start | streak_end |
|---|---|---|---|
| 105 | 7 | 2026-09-19 | 2026-09-25 |
| 112 | 7 | 2026-08-10 | 2026-08-16 |
| 104 | 5 | 2026-09-01 | 2026-09-05 |
| 109 | 4 | 2026-07-20 | 2026-07-23 |
| 105 | 3 | 2026-07-10 | 2026-07-12 |

*(5 rows)*

**Expected output (b)**

| longest | users |
|---|---|
| 7 | 2 |
| 5 | 1 |
| 4 | 1 |
| 2 | 12 |
| 1 | 4 |

*(5 rows)*

<details>
<summary>Hint</summary>

`SELECT DISTINCT user_id, event_ts::date`, then `d - ROW_NUMBER() OVER (PARTITION BY user_id ORDER BY d)::int` as the island key; group by user and key.
</details>

<details>
<summary>Key insight (open after solving)</summary>

Users 105 and 112 both reach 7 days in a row. User 105 also has a separate 3-day streak, which is why (a) can list the same user twice and why (b) takes the `MAX` per user. Forgetting `DISTINCT` on the dates would make several events on one day break the arithmetic.
</details>


### Q8. RFM customer segmentation  *(Hard)*

**Scenario:** CRM wants to score customers on Recency, Frequency and Monetary value as of `2026-09-30` (non-cancelled orders).

**Task:** For each ordering customer compute `recency_days` (since the last order), `frequency` (orders), `monetary` (net spend) and scores `r_score, f_score, m_score` from `NTILE(3)` (3 = best; break ties by `customer_id`). Segment by the total score: **8 or 9** = `'Champion'`, **6 to 7** = `'Loyal'`, **4 to 5** = `'Needs attention'`, **3** = `'At risk'`. Order by total score descending, then monetary descending, then name. Columns: `full_name, recency_days, frequency, monetary, r_score, f_score, m_score, segment`.

**Expected output**

| full_name | recency_days | frequency | monetary | r_score | f_score | m_score | segment |
|---|---|---|---|---|---|---|---|
| Lakshmi Menon | 5 | 7 | 248700.00 | 3 | 3 | 3 | Champion |
| Priya Nair | 3 | 4 | 104746.00 | 3 | 3 | 3 | Champion |
| Sneha Iyer | 16 | 4 | 82820.00 | 3 | 3 | 2 | Champion |
| Vikram Singh | 65 | 3 | 99655.00 | 2 | 2 | 3 | Loyal |
| Aarav Mehta | 66 | 5 | 75850.00 | 2 | 3 | 2 | Loyal |
| Karthik Raja | 51 | 5 | 75850.00 | 2 | 3 | 2 | Loyal |
| Rohan Gupta | 159 | 3 | 135020.00 | 1 | 2 | 3 | Loyal |
| Divya Sharma | 111 | 3 | 121830.00 | 1 | 2 | 3 | Loyal |
| Farhan Ali | 57 | 3 | 89614.00 | 2 | 2 | 2 | Loyal |
| Ananya Das | 107 | 2 | 98650.00 | 2 | 1 | 2 | Needs attention |
| Siddharth Rao | 7 | 2 | 47472.50 | 3 | 1 | 1 | Needs attention |
| Rahul Verma | 20 | 1 | 42480.00 | 3 | 1 | 1 | Needs attention |
| Arjun Reddy | 120 | 3 | 74948.00 | 1 | 2 | 1 | Needs attention |
| Pooja Joshi | 149 | 1 | 73530.00 | 1 | 1 | 1 | At risk |
| Imran Khan | 120 | 2 | 22917.50 | 1 | 1 | 1 | At risk |
| Meera Pillai | 212 | 1 | 14090.00 | 1 | 1 | 1 | At risk |

*(16 rows)*

<details>
<summary>Hint</summary>

Recency is better when it is **smaller**, so order that score by `recency_days DESC` (the stalest customers get 1). Frequency and monetary use ascending order (more is better). Build the three metrics in one CTE and the three scores in the next.
</details>

<details>
<summary>Key insight (open after solving)</summary>

16 customers into 3 buckets gives 6, 5 and 5 customers. The direction of the recency score is the most common mistake: a high recency number is bad. The segment thresholds are a business choice, not a SQL rule. Lakshmi Menon, Priya Nair and Sneha Iyer come out as champions; Rohan Gupta spends a lot but is 159 days stale, so he is only 'Loyal'.
</details>


### Q9. Basket analysis  *(Medium)*

**Scenario:** Merchandising wants to know what is bought together in the same order (non-cancelled orders).

**Task:** (a) Product pairs that appear together in **at least 3** orders: `product_a, product_b, orders_together`, most first, ties by product names (list each pair once). (b) The 6 most common **category** pairs: `category_a, category_b, orders_together` (label the uncategorised product `'Uncategorised'`, list each pair once, ties by category names).

**Expected output (a)**

| product_a | product_b | orders_together |
|---|---|---|
| Noise Cancelling Headphones | Office Chair Ergo | 5 |
| Laptop Pro 14 | Cotton Hoodie | 3 |
| Noise Cancelling Headphones | Bookshelf Oak | 3 |
| Noise Cancelling Headphones | Running Shoes | 3 |
| Office Chair Ergo | Bookshelf Oak | 3 |

*(5 rows)*

**Expected output (b)**

| category_a | category_b | orders_together |
|---|---|---|
| Electronics | Furniture | 13 |
| Apparel | Electronics | 11 |
| Electronics | Stationery | 9 |
| Furniture | Stationery | 6 |
| Apparel | Furniture | 5 |
| Electronics | Uncategorised | 4 |

*(6 rows)*

<details>
<summary>Hint</summary>

Self join `order_items` on `a.order_id = b.order_id AND a.product_id < b.product_id`; the `<` lists each pair once and avoids pairing a product with itself. Count `DISTINCT a.order_id`.
</details>

<details>
<summary>Key insight (open after solving)</summary>

Noise Cancelling Headphones with Office Chair Ergo appear in 5 orders, clearly the strongest pair. `a.product_id < b.product_id` is the self-join trick for unordered pairs. Count distinct orders, not rows: an order can contain a product more than once.
</details>


### Q10. Rolling 30-day revenue vs the previous 30 days  *(Hard)*

**Scenario:** The Online team compares the latest 30-day revenue with the 30 days before it.

**Task:** For the **Online** channel show, for 26 to 30 Sep, `sale_date, rolling_30d` (sum of the day and the previous 29 days), `rolling_30d_prev` (the same measure 30 days earlier) and `growth_pct` (1 decimal). Only use **complete** 30-day windows.

**Expected output**

| sale_date | rolling_30d | rolling_30d_prev | growth_pct |
|---|---|---|---|
| 2026-09-26 | 1792330.00 | 1704930.00 | 5.1 |
| 2026-09-27 | 1788740.00 | 1709740.00 | 4.6 |
| 2026-09-28 | 1785010.00 | 1713080.00 | 4.2 |
| 2026-09-29 | 1798040.00 | 1698850.00 | 5.8 |
| 2026-09-30 | 1783620.00 | 1717520.00 | 3.8 |

*(5 rows)*

<details>
<summary>Hint</summary>

`SUM(revenue) OVER (ORDER BY sale_date RANGE BETWEEN INTERVAL '29 days' PRECEDING AND CURRENT ROW)` plus a `COUNT(*)` over the same frame. Keep rows with 30 days, then self join on `sale_date - 30`. Filter the dates **after** the windows.
</details>

<details>
<summary>Key insight (open after solving)</summary>

Two ideas combined: a calendar-based window (`RANGE` with an interval) and a self join on shifted dates. The first complete window ends on 30 Jul, so a complete previous window only exists from 29 Aug. Revenue is up about 4% to 6% in the last days of September.
</details>


### Q11. Weekly active users  *(Medium)*

**Scenario:** Product tracks weekly active users (WAU): distinct users with at least one event in the week.

**Task:** Show `week_start` (Monday), `active_users`, `prev_week` and `wow_change_pct` (1 decimal) for every week in the data, ordered by week.

**Expected output**

| week_start | active_users | prev_week | wow_change_pct |
|---|---|---|---|
| 2026-06-29 | 9 | NULL | NULL |
| 2026-07-06 | 9 | 9 | 0.0 |
| 2026-07-13 | 12 | 9 | 33.3 |
| 2026-07-20 | 13 | 12 | 8.3 |
| 2026-07-27 | 12 | 13 | -7.7 |
| 2026-08-03 | 16 | 12 | 33.3 |
| 2026-08-10 | 15 | 16 | -6.3 |
| 2026-08-17 | 13 | 15 | -13.3 |
| 2026-08-24 | 12 | 13 | -7.7 |
| 2026-08-31 | 14 | 12 | 16.7 |
| 2026-09-07 | 12 | 14 | -14.3 |
| 2026-09-14 | 14 | 12 | 16.7 |
| 2026-09-21 | 14 | 14 | 0.0 |
| 2026-09-28 | 8 | 14 | -42.9 |

*(14 rows)*

<details>
<summary>Hint</summary>

`DATE_TRUNC('week', event_ts)::date`, `COUNT(DISTINCT user_id)`, then `LAG` over the weekly result.
</details>

<details>
<summary>Key insight (open after solving)</summary>

The first and last weeks are **partial**: the data starts on Wednesday 1 July and ends on Wednesday 30 Sep, so the final 42.9% 'drop' is just three days of data against a full week. Flag or exclude partial periods before reporting a trend. `DATE_TRUNC('week', ...)` starts weeks on Monday.
</details>


### Q12. Comebacks: users who returned after 21+ days away  *(Bonus (Hard))*

**Scenario:** Re-engagement wants to know who came back after a long silence.

**Task:** For each return after **21 or more days** without activity show `user_id, last_active_before, returned_on, days_away`, longest absence first, ties by `user_id`. (Show the top 6.) Then count them.

**Expected output**

| user_id | last_active_before | returned_on | days_away |
|---|---|---|---|
| 113 | 2026-07-17 | 2026-09-01 | 46 |
| 119 | 2026-07-17 | 2026-08-23 | 37 |
| 115 | 2026-07-18 | 2026-08-16 | 29 |
| 105 | 2026-08-20 | 2026-09-12 | 23 |
| 111 | 2026-09-01 | 2026-09-22 | 21 |
| 118 | 2026-08-19 | 2026-09-09 | 21 |

*(6 rows)*

Total comebacks:

| comebacks | users |
|---|---|
| 6 | 6 |

*(1 rows)*

<details>
<summary>Hint</summary>

`SELECT DISTINCT user_id, event_ts::date`, then `LAG(d) OVER (PARTITION BY user_id ORDER BY d)` and filter `d - prev_d >= 21`.
</details>

<details>
<summary>Key insight (open after solving)</summary>

This is a gaps-and-islands variant: instead of grouping consecutive days, you look at the size of the gap between active days. The first active day of each user has no previous day, so its gap is NULL and is filtered out automatically.
</details>


## 4. Interview practice on LeetCode

Public problems that use the same ideas (titles as I remember them: please confirm numbers on the site):

| Pattern | Problem |
|---------|---------|
| Consecutive rows and streaks (gaps and islands) | 180 *Consecutive Numbers*, 601 *Human Traffic of Stadium* |
| Retention and next-day return | 550 *Game Play Analysis IV* |
| Running totals and moving averages | 534 *Game Play Analysis III*, 1321 *Restaurant Growth* |
| Conversion ratios | 1934 *Confirmation Rate* |

## 5. Next
Capstone: one end-to-end case study that uses SQL for every step, from a messy dataset to a written recommendation.
