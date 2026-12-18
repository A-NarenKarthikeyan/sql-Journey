# Module 06 (Part A): Advanced Window Functions, Set Operators, Calendars and Summaries

**`NTILE`, `PERCENT_RANK`, `CUME_DIST`, percentiles, `FIRST_VALUE` / `LAST_VALUE`, `UNION` / `INTERSECT` / `EXCEPT`, `generate_series` calendars, `STRING_AGG`, `FILTER` and outlier detection.** Every query and expected output on this sheet was run on **PostgreSQL 16**.

> Rules of this sheet: write your own query first, compare with the expected output, then open the *Key insight*. Use semicolons, write out every filter the question asks for, and add tie-breakers wherever a sort could tie.

## 1. Setup
```bash
createdb sql_practice            # skip if it already exists
psql -d sql_practice -f ../datasets/shopsphere_retail.sql
psql -d sql_practice -f ../datasets/shopsphere_daily_sales.sql     # Q6 (b) and Q9
```
Net revenue of a line = `quantity * unit_price * (1 - COALESCE(discount_pct, 0) / 100.0)`. The reference date for "as of" questions is `2026-09-30`.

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

### NTILE, PERCENT_RANK, CUME_DIST
```sql
NTILE(n)        OVER (ORDER BY x)   -- split the ordered rows into n buckets of (almost) equal SIZE
PERCENT_RANK()  OVER (ORDER BY x)   -- (rank - 1) / (rows - 1): 0 for the lowest, 1 for the highest
CUME_DIST()     OVER (ORDER BY x)   -- share of rows with a value <= the current one: (0, 1]
```
| v | tile2 | pct_rank | cume_dist |
|---|---|---|---|
| 10 | 1 | 0.00 | 0.20 |
| 20 | 1 | 0.25 | 0.60 |
| 20 | 1 | 0.25 | 0.60 |
| 30 | 2 | 0.75 | 0.80 |
| 40 | 2 | 1.00 | 1.00 |

*(5 rows)*

`NTILE` splits by **position**, not by value: when the rows do not divide evenly the first buckets get one extra row, and tied values can land in different buckets.

### Percentiles and the median
```sql
PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY x)   -- interpolates between values (the true median)
PERCENTILE_DISC(0.5) WITHIN GROUP (ORDER BY x)   -- returns an actual value from the data
```
| cont_median | disc_median |
|---|---|
| 25.0 | 20 |

*(1 rows)*

`PERCENTILE_CONT` returns `double precision`, so cast with `::numeric` before `ROUND(x, 2)`. These are ordered-set aggregates (they use `WITHIN GROUP`), not window functions, and can be used with `GROUP BY`.

### FIRST_VALUE, LAST_VALUE, NTH_VALUE and the frame trap
```sql
FIRST_VALUE(x) OVER (PARTITION BY g ORDER BY d)
LAST_VALUE(x)  OVER (PARTITION BY g ORDER BY d ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING)
NTH_VALUE(x, 2) OVER (...)       -- the 2nd row of the frame
```
With an `ORDER BY` and no frame, the default frame ends at the **current row**, so `LAST_VALUE` simply returns the current row. Spell the frame out:
| d | v | default_frame | full_frame |
|---|---|---|---|
| 1 | a | a | c |
| 2 | b | b | c |
| 3 | c | c | c |

*(3 rows)*

### Set operators
| Operator | Returns | Duplicates |
|----------|---------|------------|
| `UNION` | rows in either query | removed |
| `UNION ALL` | rows in either query | **kept** (faster) |
| `INTERSECT` | rows in both | removed |
| `EXCEPT` | rows in the first but not the second | removed (**order matters**) |

Rules: both queries need the same number of columns with compatible types, and `ORDER BY` goes once at the very end.
| op | result |
|---|---|
| UNION | 1,2,3,4 |
| UNION ALL | 1,2,3,3,3,4 |
| INTERSECT | 3 |
| a EXCEPT b | 1,2 |
| b EXCEPT a | 4 |

*(5 rows)*

### Calendars with generate_series
```sql
SELECT d::date FROM generate_series(DATE '2026-08-13', DATE '2026-08-17', INTERVAL '1 day') AS d;
```
`GROUP BY` can only show periods that exist in the data. To show empty periods, generate the calendar and **LEFT JOIN the data onto it** (conditions on the data table go in `ON`).

### STRING_AGG and FILTER
```sql
STRING_AGG(DISTINCT col, ', ' ORDER BY col)          -- one comma-separated cell per group
COUNT(*) FILTER (WHERE status = 'Delivered')         -- conditional aggregate, cleaner than CASE
```
With `DISTINCT`, the `ORDER BY` expression must match the aggregated expression.

### Outliers with the IQR rule
`IQR = Q3 - Q1`. A value is an outlier when it is above `Q3 + 1.5 * IQR` or below `Q1 - 1.5 * IQR`.

## 3. Practice questions

### Q1. Spend quartiles (NTILE)  *(Medium)*

**Scenario:** Marketing wants to split ordering customers into four equal groups by net spend (non-cancelled orders).

**Task:** (a) For every customer with orders show `full_name, spend, spend_quartile`, where quartile 1 is the top spenders (use `NTILE(4)`; break ties by `customer_id`). Highest spend first. (b) Summarise each quartile: `spend_quartile, customers, total_spend, min_spend, max_spend`.

**Expected output (a)**

| full_name | spend | spend_quartile |
|---|---|---|
| Lakshmi Menon | 248700.00 | 1 |
| Rohan Gupta | 135020.00 | 1 |
| Divya Sharma | 121830.00 | 1 |
| Priya Nair | 104746.00 | 1 |
| Vikram Singh | 99655.00 | 2 |
| Ananya Das | 98650.00 | 2 |
| Farhan Ali | 89614.00 | 2 |
| Sneha Iyer | 82820.00 | 2 |
| Aarav Mehta | 75850.00 | 3 |
| Karthik Raja | 75850.00 | 3 |
| Arjun Reddy | 74948.00 | 3 |
| Pooja Joshi | 73530.00 | 3 |
| Siddharth Rao | 47472.50 | 4 |
| Rahul Verma | 42480.00 | 4 |
| Imran Khan | 22917.50 | 4 |
| Meera Pillai | 14090.00 | 4 |

*(16 rows)*

**Expected output (b)**

| spend_quartile | customers | total_spend | min_spend | max_spend |
|---|---|---|---|---|
| 1 | 4 | 610296.00 | 104746.00 | 248700.00 |
| 2 | 4 | 370739.00 | 82820.00 | 99655.00 |
| 3 | 4 | 300178.00 | 73530.00 | 75850.00 |
| 4 | 4 | 126960.00 | 14090.00 | 47472.50 |

*(4 rows)*

<details>
<summary>Hint</summary>

`NTILE(4) OVER (ORDER BY spend DESC, customer_id)`. For (b) put the quartile in a CTE and group by it.
</details>

<details>
<summary>Key insight (open after solving)</summary>

Sixteen customers divide evenly into four groups of four. If the count were 17, the first quartile would get 5. `NTILE` cuts by row position: it never keeps tied customers together. Quartile 1 (four customers) holds **43.3%** of all revenue (610296.00 of 1408173.00).
</details>


### Q2. Median vs mean order value  *(Medium)*

**Scenario:** Finance reports the average order value, but a few huge orders may distort it.

**Task:** (a) For non-cancelled orders show `orders, mean_order, median_order, p90_order` (2 decimals). (b) By city, for cities with **at least 4 orders**, show `city, orders, mean_order, median_order`, highest median first, ties by city.

**Expected output (a)**

| orders | mean_order | median_order | p90_order |
|---|---|---|---|
| 49 | 28738.22 | 21000.00 | 72252.40 |

*(1 rows)*

**Expected output (b)**

| city | orders | mean_order | median_order |
|---|---|---|---|
| Pune | 4 | 48840.00 | 50615.00 |
| Delhi | 7 | 39593.57 | 42480.00 |
| Hyderabad | 5 | 24484.10 | 21050.00 |
| Bengaluru | 11 | 30138.18 | 21000.00 |
| Mumbai | 7 | 14109.64 | 11592.50 |
| Chennai | 12 | 22517.50 | 10380.00 |

*(6 rows)*

<details>
<summary>Hint</summary>

Order totals in a CTE first. `PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY order_total)::numeric`, and `HAVING COUNT(*) >= 4`.
</details>

<details>
<summary>Key insight (open after solving)</summary>

The mean (28738.22) is well above the median (21000.00): a few very large orders pull the average up. Chennai shows it strongly: mean 22517.50 against a median of just 10380.00. For skewed money data, report the median alongside the mean.
</details>


### Q3. First vs latest order (FIRST_VALUE / LAST_VALUE)  *(Hard)*

**Scenario:** CRM wants to know whether customers' order sizes grow or shrink over time.

**Task:** For customers **101 and 106** list every non-cancelled order with `customer_id, order_id, order_date, order_total, first_order_total, latest_order_total, change_first_to_latest_pct` (1 decimal), ordered by customer, date, order id. `latest_order_total` is the customer's last order, repeated on every row.

**Expected output**

| customer_id | order_id | order_date | order_total | first_order_total | latest_order_total | change_first_to_latest_pct |
|---|---|---|---|---|---|---|
| 101 | 1003 | 2026-01-29 | 900.00 | 900.00 | 14150.00 | 1472.2 |
| 101 | 1012 | 2026-02-11 | 1440.00 | 900.00 | 14150.00 | 1472.2 |
| 101 | 1022 | 2026-03-23 | 23160.00 | 900.00 | 14150.00 | 1472.2 |
| 101 | 1036 | 2026-06-19 | 36200.00 | 900.00 | 14150.00 | 1472.2 |
| 101 | 1041 | 2026-07-26 | 14150.00 | 900.00 | 14150.00 | 1472.2 |
| 106 | 1033 | 2026-06-14 | 71650.00 | 71650.00 | 27000.00 | -62.3 |
| 106 | 1035 | 2026-06-15 | 27000.00 | 71650.00 | 27000.00 | -62.3 |

*(7 rows)*

**Trap:** `LAST_VALUE` without a frame clause just echoes the current row. For customer 106 it gives:

| customer_id | order_id | order_total | last_value_default_frame |
|---|---|---|---|
| 106 | 1033 | 71650.00 | 71650.00 |
| 106 | 1035 | 27000.00 | 27000.00 |

*(2 rows)*

<details>
<summary>Hint</summary>

`FIRST_VALUE(order_total) OVER (PARTITION BY customer_id ORDER BY order_date, order_id)` and `LAST_VALUE(...)` with `ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING`.
</details>

<details>
<summary>Key insight (open after solving)</summary>

The default frame stops at the current row, so `LAST_VALUE` returns the current row's value. Extending the frame to `UNBOUNDED FOLLOWING` lets it see the whole partition. Aarav Mehta's orders grew from 900.00 to 14150.00 (+1472.2%), while Ananya Das's second order was 62.3% smaller than her first.
</details>


### Q4. Who stayed, who left, who came back (INTERSECT / EXCEPT / UNION)  *(Medium)*

**Scenario:** Retention compares customers active in **Q1** (Jan to Mar 2026) with those active in **Q3** (Jul to Sep 2026), using non-cancelled orders.

**Task:** Using set operators on customer ids, show: (a) customers active in **both** quarters, (b) customers active in Q1 **but not** Q3, (c) customers active in Q3 **but not** Q1, and (d) the number of customers active in **either** quarter. List `customer_id, full_name` ordered by `customer_id`.

**Expected output (a) both quarters**

| customer_id | full_name |
|---|---|
| 101 | Aarav Mehta |
| 102 | Priya Nair |
| 104 | Sneha Iyer |
| 105 | Karthik Raja |
| 107 | Vikram Singh |
| 112 | Lakshmi Menon |

*(6 rows)*

**Expected output (b) Q1 only (lost)**

| customer_id | full_name |
|---|---|
| 103 | Rohan Gupta |
| 108 | Meera Pillai |
| 109 | Arjun Reddy |
| 110 | Divya Sharma |
| 111 | Imran Khan |

*(5 rows)*

**Expected output (c) Q3 only (new or returning)**

| customer_id | full_name |
|---|---|
| 113 | Rahul Verma |
| 115 | Siddharth Rao |
| 117 | Farhan Ali |

*(3 rows)*

**Expected output (d) either quarter**

| active_in_either |
|---|
| 14 |

*(1 rows)*

<details>
<summary>Hint</summary>

Two queries: `SELECT DISTINCT customer_id FROM orders WHERE ... Q1 dates` and the same for Q3. Combine with `INTERSECT`, `EXCEPT` or `UNION`, then join the result to `customers`.
</details>

<details>
<summary>Key insight (open after solving)</summary>

6 + 5 + 3 = 14: the three groups partition everyone active in either quarter. `EXCEPT` is directional: Q1 EXCEPT Q3 is not the same as Q3 EXCEPT Q1. Set operators remove duplicates automatically, so `DISTINCT` is optional but harmless.
</details>


### Q5. Customer timeline with UNION ALL  *(Medium)*

**Scenario:** Support wants one chronological timeline of everything that happened for customer **107 (Vikram Singh)**.

**Task:** (a) Build a timeline of `activity_date, activity, reference` from four sources: orders placed, orders shipped (non-NULL ship date), payments and returns. Use the labels `'Order placed'`, `'Order shipped'`, `'Payment'`, `'Return'`, and references like `'order 1042'`, `'payment 5042'`, `'item 17'`. Order by date, activity, reference. (b) Using `orders` only, how many rows do `order_date` and `ship_date` give together with `UNION ALL`, and with `UNION`?

**Expected output (a)**

| activity_date | activity | reference |
|---|---|---|
| 2026-01-30 | Order placed | order 1004 |
| 2026-01-30 | Payment | payment 5003 |
| 2026-01-31 | Order shipped | order 1004 |
| 2026-02-05 | Order placed | order 1009 |
| 2026-02-05 | Payment | payment 5008 |
| 2026-02-09 | Order shipped | order 1009 |
| 2026-02-17 | Return | item 17 |
| 2026-07-27 | Order placed | order 1042 |
| 2026-07-27 | Payment | payment 5042 |
| 2026-08-01 | Order shipped | order 1042 |

*(10 rows)*

**Expected output (b)**

| rows_union_all | rows_union_distinct |
|---|---|
| 98 | 84 |

*(1 rows)*

<details>
<summary>Hint</summary>

One `SELECT` per source with the same three columns, glued with `UNION ALL`, then one `ORDER BY` at the end. Cast or concatenate text so the column types match.
</details>

<details>
<summary>Key insight (open after solving)</summary>

`UNION ALL` keeps every row, which is what a timeline needs. `UNION` would silently merge two rows that happen to have the same date, label and reference, and it has to sort or hash the data to do so. In (b), 98 rows become 84 distinct dates: use `UNION` only when you actually want de-duplication.
</details>


### Q6. Calendars: show the empty periods (generate_series)  *(Hard)*

**Scenario:** A weekly order report omits weeks with no orders, which hides slow periods. The Store channel report also skips its closed days.

**Task:** (a) For the 39 Monday-start weeks from `2026-01-05` to `2026-09-28`, count non-cancelled orders per week and show how many weeks there are, how many have **zero** orders, and the first empty week: `weeks, empty_weeks, first_empty_week`. (b) For the Store channel from 13 to 17 Aug 2026 show every day with its revenue, using `0` for the closed day: `sale_date, revenue`.

**Expected output (a)**

| weeks | empty_weeks | first_empty_week |
|---|---|---|
| 39 | 12 | 2026-01-05 |

*(1 rows)*

**Expected output (b)**

| sale_date | revenue |
|---|---|
| 2026-08-13 | 39260.00 |
| 2026-08-14 | 53090.00 |
| 2026-08-15 | 0 |
| 2026-08-16 | 52700.00 |
| 2026-08-17 | 35610.00 |

*(5 rows)*

<details>
<summary>Hint</summary>

`generate_series(start, end, INTERVAL '7 days')` as the left side, then `LEFT JOIN orders ON order_date >= week_start AND order_date < week_start + 7 AND status filter`. Put the status filter in `ON`.
</details>

<details>
<summary>Key insight (open after solving)</summary>

12 of the 39 weeks had no orders at all, something a plain `GROUP BY week` would never show. The calendar is the left table, so every period survives; filters on the data table belong in `ON` (the rule from Module 02). This also fixes the missing-month problem from Module 05 (Q4).
</details>


### Q7. Customer profile cells and a status matrix (STRING_AGG, FILTER)  *(Medium)*

**Scenario:** Account managers want a one-line profile per customer and a quick status matrix per city.

**Task:** (a) For the **8 customers with the most non-cancelled orders** show `full_name, orders, categories`, where `categories` is a comma-separated, alphabetical list of the **distinct** categories bought (label the uncategorised product `'Uncategorised'`). Order by orders descending, then name. (b) Per city show `city, orders, delivered, returned, cancelled, lost_pct` (1 decimal; lost = returned or cancelled), using all orders, ordered by orders descending then city.

**Expected output (a)**

| full_name | orders | categories |
|---|---|---|
| Lakshmi Menon | 7 | Apparel, Electronics, Furniture, Stationery |
| Aarav Mehta | 5 | Apparel, Electronics, Furniture, Stationery, Uncategorised |
| Karthik Raja | 5 | Apparel, Electronics, Furniture, Stationery |
| Priya Nair | 4 | Apparel, Electronics, Stationery |
| Sneha Iyer | 4 | Apparel, Electronics, Furniture |
| Arjun Reddy | 3 | Electronics, Stationery, Uncategorised |
| Divya Sharma | 3 | Electronics, Furniture, Stationery, Uncategorised |
| Farhan Ali | 3 | Apparel, Electronics, Furniture, Stationery |

*(8 rows)*

**Expected output (b)**

| city | orders | delivered | returned | cancelled | lost_pct |
|---|---|---|---|---|---|
| Chennai | 12 | 11 | 0 | 0 | 0.0 |
| Bengaluru | 11 | 6 | 3 | 0 | 27.3 |
| Delhi | 8 | 5 | 1 | 1 | 25.0 |
| Mumbai | 7 | 6 | 1 | 0 | 14.3 |
| Hyderabad | 6 | 3 | 0 | 1 | 16.7 |
| Pune | 4 | 2 | 2 | 0 | 50.0 |
| Kochi | 2 | 1 | 0 | 1 | 50.0 |
| Kolkata | 2 | 2 | 0 | 0 | 0.0 |

*(8 rows)*

<details>
<summary>Hint</summary>

`STRING_AGG(DISTINCT label, ', ' ORDER BY label)` where `label` is the same `COALESCE` expression in both places. For (b) use `COUNT(*) FILTER (WHERE ...)`.
</details>

<details>
<summary>Key insight (open after solving)</summary>

`STRING_AGG` collapses many rows into one cell, ideal for profiles and exports. `FILTER` is the readable form of conditional aggregation: the same job as `SUM(CASE WHEN ... THEN 1 ELSE 0 END)` with less noise. Pune and Kochi lose half of their orders, but on only 4 and 2 orders; Bengaluru loses 27.3% of 11 orders, which is a firmer signal.
</details>


### Q8. Order value outliers (IQR rule)  *(Hard)*

**Scenario:** Fraud and finance teams want to flag unusually large orders (non-cancelled).

**Task:** (a) Compute `q1, q3, iqr, upper_fence` of the order totals (2 decimals), where `upper_fence = q3 + 1.5 * iqr`. (b) List the orders above the fence: `order_id, full_name, order_total`, largest first.

**Expected output (a)**

| q1 | q3 | iqr | upper_fence |
|---|---|---|---|
| 5740.00 | 36500.00 | 30760.00 | 82640.00 |

*(1 rows)*

**Expected output (b)**

| order_id | full_name | order_total |
|---|---|---|
| 1039 | Lakshmi Menon | 138420.00 |
| 1018 | Divya Sharma | 93600.00 |

*(2 rows)*

<details>
<summary>Hint</summary>

`PERCENTILE_CONT(0.25)` and `(0.75)` in one CTE, then `CROSS JOIN` that single row to the order totals for (b).
</details>

<details>
<summary>Key insight (open after solving)</summary>

Two orders (138420.00 and 93600.00) exceed the 82640.00 fence. A `CROSS JOIN` to a one-row CTE is the normal way to compare every row with a computed threshold. An outlier is a prompt to investigate, not an instruction to delete.
</details>


### Q9. Top-decile days (PERCENT_RANK / CUME_DIST)  *(Medium)*

**Scenario:** The Online team wants to know what it takes to have a top 10% day.

**Task:** (a) Among the 92 Online days, count the days with `PERCENT_RANK() >= 0.9`, and give the lowest revenue among them: `days, top_decile_days, threshold_revenue`. (b) Show the 3 best days with `sale_date, revenue, percent_rank, cume_dist` (3 decimals).

**Expected output (a)**

| days | top_decile_days | threshold_revenue |
|---|---|---|
| 92 | 10 | 66330.00 |

*(1 rows)*

**Expected output (b)**

| sale_date | revenue | percent_rank | cume_dist |
|---|---|---|---|
| 2026-09-11 | 74510.00 | 1.000 | 1.000 |
| 2026-09-25 | 70660.00 | 0.989 | 0.989 |
| 2026-08-31 | 70480.00 | 0.978 | 0.978 |

*(3 rows)*

<details>
<summary>Hint</summary>

Compute `PERCENT_RANK() OVER (ORDER BY revenue)` in a CTE, then filter and aggregate outside it. Cast to `::numeric` before `ROUND`.
</details>

<details>
<summary>Key insight (open after solving)</summary>

With 92 days, the percent rank of the k-th lowest day is (k-1)/91, so the top decile starts at the 83rd-lowest day and ten days qualify. `PERCENT_RANK` starts at 0 and ends at 1; `CUME_DIST` ends at 1 but never equals 0.
</details>


### Q10. Customer snapshot (everything together)  *(Hard)*

**Scenario:** Leadership wants a compact profile of the top customers.

**Task:** For the **6 highest-spending** customers (non-cancelled orders) show `full_name, spend_quartile, orders, first_order, latest_order, days_since_last, status, categories`, where `status` is **Active** (30 days or fewer since the last order as of `2026-09-30`), **At risk** (31 to 90) or **Lapsed** (over 90), and `categories` is the alphabetical list of distinct categories. Highest spend first.

**Expected output**

| full_name | spend_quartile | orders | first_order | latest_order | days_since_last | status | categories |
|---|---|---|---|---|---|---|---|
| Lakshmi Menon | 1 | 7 | 2026-02-04 | 2026-09-25 | 5 | Active | Apparel, Electronics, Furniture, Stationery |
| Rohan Gupta | 1 | 3 | 2026-01-24 | 2026-04-24 | 159 | Lapsed | Apparel, Electronics, Stationery, Uncategorised |
| Divya Sharma | 1 | 3 | 2026-03-06 | 2026-06-11 | 111 | Lapsed | Electronics, Furniture, Stationery, Uncategorised |
| Priya Nair | 1 | 4 | 2026-02-03 | 2026-09-27 | 3 | Active | Apparel, Electronics, Stationery |
| Vikram Singh | 2 | 3 | 2026-01-30 | 2026-07-27 | 65 | At risk | Apparel, Electronics, Furniture, Stationery |
| Ananya Das | 2 | 2 | 2026-06-14 | 2026-06-15 | 107 | Lapsed | Electronics, Furniture |

*(6 rows)*

<details>
<summary>Hint</summary>

Three CTEs: one for customer spend, one for order stats (`MIN`, `MAX`, `COUNT`), one for `STRING_AGG` categories. `NTILE(4)` must run **before** the `LIMIT`, over all customers.
</details>

<details>
<summary>Key insight (open after solving)</summary>

Each CTE answers one question at the right grain (customer), and the final query only joins them. If you aggregated categories in the same query as the order totals, the joins would multiply rows (the fan-out from Module 02). The quartile is computed across all 16 customers first, then the list is cut to 6.
</details>


## 4. Interview practice on LeetCode

Public problems that use the same ideas (titles as I remember them: please confirm numbers on the site):

| Pattern | Problem |
|---------|---------|
| Median | 569 *Median Employee Salary* |
| Complete grid with `CROSS JOIN` + `LEFT JOIN` (the calendar idea) | 1280 *Students and Examinations* |
| Latest or best row per group | 1112 *Highest Grade For Each Student* |

## 5. Next
Module 07 turns these tools into analyst patterns: cohorts, funnels, sessions, streaks, RFM and basket analysis.
