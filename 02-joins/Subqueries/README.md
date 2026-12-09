# Module 03 (Part B): Subqueries, CASE WHEN, COALESCE / NULL handling, String & Date functions

Practised on the same ShopSphere retail dataset as Module 02, so the questions feel like one connected analyst workload.

> Rules of this sheet: write your own query first, compare with the expected output, then open the *Key insight*. Use semicolons, and write out every filter the question asks for. For "as of" questions use the fixed reference date `2026-09-30`, never `CURRENT_DATE`.

## 1. Setup
```bash
createdb sql_practice
psql -d sql_practice -f ../datasets/shopsphere_retail.sql
```

### Data model
```
categories ─< products ─< order_items >─ orders >─ customers (self: referred_by)
                  │                         │
                  └──── returns ────────────┘ (returns.order_item_id -> order_items)
employees (self: manager_id) ─< orders.sales_rep_id
payments  (external gateway feed; order_id has NO foreign key)
```

| Table | Rows | Grain / notes |
|-------|------|---------------|
| `categories` | 6 | 2 categories have no products (Home Appliances, Toys) |
| `products` | 16 | 3 products never sold; *Gift Card* has `category_id = NULL` |
| `customers` | 20 | 4 customers never ordered; `referred_by` is a self reference; messy `email` / `phone` |
| `employees` | 10 | `manager_id` self reference; one Sales Executive with zero orders |
| `orders` | 52 | Statuses: Placed, Shipped, Delivered, Cancelled, Returned; `sales_rep_id` NULL = online order |
| `order_items` | 110 | One row per product on an order; `discount_pct` has NULLs |
| `payments` | 50 | Gateway feed, **no FK**: some orders unpaid, some orders paid in 2 instalments, 3 orphan payments |
| `returns` | 9 | One row per returned order line |

**Net revenue** of a line = `quantity * unit_price * (1 - COALESCE(discount_pct, 0) / 100.0)`.
**Reference date** for "as of" questions = `2026-09-30` (never use `CURRENT_DATE`, so your results match).

## 2. Syntax refresher (with expected output)

### Subquery types
| Type | Where it lives | Returns | Example use |
|------|----------------|---------|-------------|
| Scalar | `WHERE`, `SELECT` | one value | rows above the overall average |
| List | `IN` / `NOT IN` | one column, many rows | customers who bought X |
| Correlated | `WHERE`, `SELECT` | re-evaluated per outer row | latest order per customer |
| `EXISTS` / `NOT EXISTS` | `WHERE` | true / false | has / has never returned an item |
| Derived table | `FROM` | a temporary table | aggregate of an aggregate |

```sql
-- scalar subquery
SELECT COUNT(*) FROM order_items
WHERE quantity > (SELECT AVG(quantity) FROM order_items);

-- correlated subquery
SELECT o.order_id FROM orders o
WHERE o.order_date = (SELECT MAX(order_date) FROM orders x WHERE x.customer_id = o.customer_id);

-- EXISTS
SELECT c.full_name FROM customers c
WHERE EXISTS (SELECT 1 FROM orders o WHERE o.customer_id = c.customer_id);

-- derived table
SELECT AVG(t.n) FROM (SELECT customer_id, COUNT(*) AS n FROM orders GROUP BY customer_id) t;
```
Example output (derived table, average orders per ordering customer):

| avg_orders |
|---|
| 3.25 |

*(1 row)*

### CASE WHEN
```sql
-- searched CASE
CASE WHEN condition1 THEN result1
     WHEN condition2 THEN result2
     ELSE default END
-- simple CASE
CASE column WHEN 'A' THEN 1 WHEN 'B' THEN 2 ELSE 0 END
```
Conditional aggregation (a pivot without PIVOT): `SUM(CASE WHEN status = 'Delivered' THEN 1 ELSE 0 END)` or `COUNT(*) FILTER (WHERE status = 'Delivered')`. CASE is evaluated top to bottom and the **first match wins**; without `ELSE` the result is NULL.

Example:

| order_status | orders | no_payment_method |
|---|---|---|
| Cancelled | 3 | 1 |
| Delivered | 36 | 6 |
| Placed | 3 | 0 |
| Returned | 7 | 1 |
| Shipped | 3 | 1 |

*(5 rows)*

### COALESCE, NULLIF and NULL behaviour
| Expression | Meaning | Example result |
|------------|---------|----------------|
| `COALESCE(a, b, c)` | first non-NULL value | `COALESCE(NULL, NULL, 5)` = `5` |
| `NULLIF(a, b)` | NULL if `a = b`, else `a` | `NULLIF(0, 0)` = `NULL` (avoids divide-by-zero) |
| `x IS NULL`, `x IS NOT NULL` | the only safe NULL tests | `x = NULL` is never true |
| `IS DISTINCT FROM` | NULL-safe inequality | `NULL IS DISTINCT FROM 1` = `true` |
| Aggregates | `COUNT(col)`, `SUM`, `AVG`, `MIN`, `MAX` ignore NULLs | `COUNT(*)` counts rows |

```sql
SELECT COALESCE(NULL, NULL, 5) AS c, NULLIF(10, 10) AS n, 100.0 / NULLIF(0, 0) AS safe_div;
```
| c | n | safe_div |
|---|---|---|
| 5 | NULL | NULL |

*(1 row)*

### String functions (PostgreSQL)
| Function | Example | Result |
|----------|---------|--------|
| `LOWER`, `UPPER`, `INITCAP` | `INITCAP('aarav mehta')` | `Aarav Mehta` *(PostgreSQL only)* |
| `TRIM`, `LTRIM`, `RTRIM` | `TRIM('  hi  ')` | `hi` |
| `LENGTH` | `LENGTH('Chennai')` | `7` |
| `LEFT`, `RIGHT`, `SUBSTRING` | `LEFT('Chennai', 3)` | `Che` |
| `POSITION` | `POSITION('@' IN 'a@b.com')` | `2` |
| `SPLIT_PART` | `SPLIT_PART('a@b.com', '@', 2)` | `b.com` |
| `REPLACE` | `REPLACE('98400-12345', '-', '')` | `9840012345` |
| `REGEXP_REPLACE` | `REGEXP_REPLACE('(+91) 984', '[^0-9]', '', 'g')` | `91984` |
| `CONCAT`, `\|\|` | `'AM' \|\| '-' \|\| '01'` | `AM-01` |
| `LIKE`, `ILIKE` | `name ILIKE 'a%'` | case-insensitive match |

Verified example:

| clean | domain | first3 | len | digits |
|---|---|---|---|---|
| aarav.mehta@gmail.com | gmail.com | Che | 7 | 919840012304 |

*(1 row)*

### Date functions (PostgreSQL)
| Function | Example | Result |
|----------|---------|--------|
| Date arithmetic | `DATE '2026-09-30' - DATE '2026-09-10'` | `20` (integer days) |
| Add interval | `DATE '2026-09-30' + INTERVAL '30 days'` | `2026-10-30` |
| `DATE_TRUNC` | `DATE_TRUNC('month', DATE '2026-09-17')` | `2026-09-01` |
| `EXTRACT` | `EXTRACT(YEAR FROM DATE '2026-09-17')` | `2026` |
| `EXTRACT(ISODOW ...)` | Monday = 1 ... Sunday = 7 | `3` for 2026-09-30 (Wednesday) |
| `AGE` | `AGE(DATE '2026-09-30', DATE '2025-03-04')` | `1 year 6 mons 26 days` *(PostgreSQL interval)* |
| `TO_CHAR` | `TO_CHAR(DATE '2026-09-30', 'DD Mon YYYY')` | `30 Sep 2026` *(PostgreSQL only)* |
| `CURRENT_DATE`, `NOW()` | today / current timestamp | changes daily, so avoid in practice answers |

Verified example:

| days_between | plus_30 | month_start | yr | isodow |
|---|---|---|---|---|
| 20 | 2026-10-30 | 2026-09-01 | 2026 | 3 |

*(1 row)*

## 3. Practice questions

### Q1. Premium order lines (scalar subquery)  *(Medium)*

**Scenario:** Pricing wants to study order lines worth more than the average line.

**Task:** (a) Average net value of an order line (all lines). (b) How many lines are above that average? (c) Show the **top 5** lines above the average: `order_item_id, order_id, product_name, line_value`, highest first, ties by `order_item_id`. Use a scalar subquery; do not hard-code the average.

**Expected output (a)**

| avg_line_value |
|---|
| 13650.48 |

*(1 row)*

**Expected output (b)**

| lines_above_avg |
|---|
| 31 |

*(1 row)*

**Expected output (c)**

| order_item_id | order_id | product_name | line_value |
|---|---|---|---|
| 81 | 1039 | Laptop Pro 14 | 136800.00 |
| 18 | 1009 | Laptop Pro 14 | 72000.00 |
| 61 | 1028 | Laptop Pro 14 | 72000.00 |
| 64 | 1030 | Laptop Pro 14 | 72000.00 |
| 85 | 1040 | Laptop Pro 14 | 72000.00 |

*(5 rows)*

<details>
<summary>Hint</summary>

`WHERE line_value_expression > (SELECT AVG(line_value_expression) FROM order_items)`.
</details>

<details>
<summary>Key insight (open after solving)</summary>

A scalar subquery runs once and its single value is reused for every row. If it could return more than one row, PostgreSQL raises an error.
</details>


### Q2. IN and NOT IN: furniture buyers who skipped apparel  *(Medium)*

**Scenario:** Cross-sell wants customers who bought **Furniture** but have **never bought Apparel** (non-cancelled orders only).

**Task:** Show `customer_id, full_name, city`, ordered by `customer_id`. Use `IN` and `NOT IN` with subqueries.

**Expected output**

| customer_id | full_name | city |
|---|---|---|
| 106 | Ananya Das | Kolkata |
| 110 | Divya Sharma | Pune |
| 111 | Imran Khan | Mumbai |
| 113 | Rahul Verma | Delhi |
| 115 | Siddharth Rao | Hyderabad |

*(5 rows)*

<details>
<summary>Hint</summary>

Two list subqueries, each going orders -> order_items -> products with `category_id = 2` / `4`.
</details>

<details>
<summary>Key insight (open after solving)</summary>

`NOT IN` is safe here only because `customer_id` in `orders` is NOT NULL. If the subquery column could contain NULL you would get zero rows (see Module 02, Q10). `NOT EXISTS` is the defensive habit.
</details>


### Q3. Latest order per customer (correlated subquery)  *(Hard)*

**Scenario:** Customer success wants each customer's most recent non-cancelled order.

**Task:** Show `full_name, order_id, order_date, order_status`, ordered by name. Use a correlated subquery on `MAX(order_date)`. Customers with no qualifying order do not appear.

**Expected output**

| full_name | order_id | order_date | order_status |
|---|---|---|---|
| Aarav Mehta | 1041 | 2026-07-26 | Delivered |
| Ananya Das | 1035 | 2026-06-15 | Delivered |
| Arjun Reddy | 1030 | 2026-06-02 | Delivered |
| Divya Sharma | 1032 | 2026-06-11 | Delivered |
| Farhan Ali | 1043 | 2026-08-04 | Delivered |
| Imran Khan | 1031 | 2026-06-02 | Delivered |
| Karthik Raja | 1046 | 2026-08-10 | Delivered |
| Lakshmi Menon | 1051 | 2026-09-25 | Placed |
| Meera Pillai | 1017 | 2026-03-02 | Delivered |
| Pooja Joshi | 1028 | 2026-05-04 | Returned |
| Priya Nair | 1052 | 2026-09-27 | Placed |
| Rahul Verma | 1047 | 2026-09-10 | Shipped |
| Rohan Gupta | 1026 | 2026-04-24 | Delivered |
| Siddharth Rao | 1050 | 2026-09-23 | Placed |
| Sneha Iyer | 1048 | 2026-09-14 | Shipped |
| Vikram Singh | 1042 | 2026-07-27 | Delivered |

*(16 rows)*

<details>
<summary>Hint</summary>

The inner query is correlated through `o2.customer_id = o.customer_id` and must exclude Cancelled orders too.
</details>

<details>
<summary>Key insight (open after solving)</summary>

The inner query re-runs conceptually for every outer row. If two orders share the latest date, both are returned; window functions (a later topic) handle that more precisely.
</details>


### Q4. EXISTS and NOT EXISTS: returns analysis  *(Hard)*

**Scenario:** Quality wants to know who returns items, and which active customers never have.

**Task:** (a) Customers with **at least one returned item** (a row in `returns` via their orders' items): `customer_id, full_name, city`. (b) Customers with at least one **non-cancelled** order but **no returned item**: `customer_id, full_name`. Both ordered by `customer_id`; use `EXISTS` / `NOT EXISTS`.

**Expected output (a)**

| customer_id | full_name | city |
|---|---|---|
| 101 | Aarav Mehta | Mumbai |
| 103 | Rohan Gupta | Delhi |
| 107 | Vikram Singh | Delhi |
| 110 | Divya Sharma | Pune |
| 112 | Lakshmi Menon | Bengaluru |
| 114 | Pooja Joshi | Pune |

*(6 rows)*

**Expected output (b)**

| customer_id | full_name |
|---|---|
| 102 | Priya Nair |
| 104 | Sneha Iyer |
| 105 | Karthik Raja |
| 106 | Ananya Das |
| 108 | Meera Pillai |
| 109 | Arjun Reddy |
| 111 | Imran Khan |
| 113 | Rahul Verma |
| 115 | Siddharth Rao |
| 117 | Farhan Ali |

*(10 rows)*

<details>
<summary>Hint</summary>

`EXISTS (SELECT 1 FROM orders o JOIN order_items oi ... JOIN returns r ... WHERE o.customer_id = c.customer_id)`.
</details>

<details>
<summary>Key insight (open after solving)</summary>

`EXISTS` stops at the first match and never multiplies rows, so it is cleaner than joining and then using DISTINCT. `NOT EXISTS` is the NULL-safe anti-join.
</details>


### Q5. Above-average customers (derived table)  *(Hard)*

**Scenario:** The account team wants customers whose **Delivered** spend is above the average Delivered spend per customer.

**Task:** First compute each customer's Delivered net spend, then compare with the average of those customer totals. Show `full_name, delivered_spend`, highest first.

**Expected output**

| full_name | delivered_spend |
|---|---|
| Rohan Gupta | 134220.00 |
| Priya Nair | 104575.00 |
| Vikram Singh | 99655.00 |
| Ananya Das | 98650.00 |
| Farhan Ali | 89614.00 |
| Lakshmi Menon | 85200.00 |
| Karthik Raja | 75850.00 |
| Arjun Reddy | 74948.00 |

*(8 rows)*

For reference, the average customer Delivered spend is:

| avg_customer_spend |
|---|
| 70820.73 |

*(1 row)*

<details>
<summary>Hint</summary>

You need an aggregate of an aggregate: a derived table (`FROM (SELECT ... GROUP BY customer) t`) inside a scalar subquery.
</details>

<details>
<summary>Key insight (open after solving)</summary>

`AVG(SUM(...))` is not allowed directly. Pre-aggregate in a derived table, then aggregate again.
</details>


### Q6. Order value bands (CASE WHEN)  *(Medium)*

**Scenario:** Finance classifies orders by net value: **Small** < 5,000, **Medium** 5,000 to under 25,000, **Large** 25,000 and above.

**Task:** For non-cancelled orders show `value_band, orders, revenue, avg_order_value`, ordered Small, Medium, Large.

**Expected output**

| value_band | orders | revenue | avg_order_value |
|---|---|---|---|
| 1-Small (<5k) | 12 | 22396.00 | 1866.33 |
| 2-Medium (5k-25k) | 15 | 218857.50 | 14590.50 |
| 3-Large (25k+) | 22 | 1166919.50 | 53041.80 |

*(3 rows)*

<details>
<summary>Hint</summary>

Compute the order total in a derived table first, then apply CASE to that total. Order by a sortable band label.
</details>

<details>
<summary>Key insight (open after solving)</summary>

CASE conditions are checked top to bottom, so the Medium branch only needs the upper bound. Ordering by the label text works only if labels sort correctly, so prefix them with 1-, 2-, 3-.
</details>


### Q7. Monthly status pivot (conditional aggregation)  *(Hard)*

**Scenario:** Operations wants a monthly health view of orders.

**Task:** For each month of `order_date` show `month, total_orders, delivered, returned, cancelled, in_progress` (Placed + Shipped) and `cancel_pct` (cancelled as % of total, 1 decimal). Use conditional aggregation.

**Expected output**

| month | total_orders | delivered | returned | cancelled | in_progress | cancel_pct |
|---|---|---|---|---|---|---|
| 2026-01-01 | 5 | 3 | 1 | 1 | 0 | 20 |
| 2026-02-01 | 11 | 10 | 1 | 0 | 0 | 0 |
| 2026-03-01 | 6 | 5 | 1 | 0 | 0 | 0 |
| 2026-04-01 | 5 | 4 | 1 | 0 | 0 | 0 |
| 2026-05-01 | 2 | 1 | 1 | 0 | 0 | 0 |
| 2026-06-01 | 7 | 5 | 1 | 1 | 0 | 14.30 |
| 2026-07-01 | 6 | 5 | 1 | 0 | 0 | 0 |
| 2026-08-01 | 4 | 3 | 0 | 1 | 0 | 25 |
| 2026-09-01 | 6 | 0 | 0 | 0 | 6 | 0 |

*(9 rows)*

<details>
<summary>Hint</summary>

`DATE_TRUNC('month', order_date)::date`, then `SUM(CASE WHEN ... THEN 1 ELSE 0 END)` per status. Group by the full expression.
</details>

<details>
<summary>Key insight (open after solving)</summary>

This is a pivot built from CASE. With `FILTER`, `COUNT(*) FILTER (WHERE order_status = 'Delivered')` does the same job. Group by the expression, not the alias.
</details>


### Q8. NULL handling: payment methods and discounts  *(Medium)*

**Scenario:** Analytics needs to know how much data is missing and how NULLs distort averages.

**Task:** (a) Orders by payment method, labelling NULL as `'Not captured'`: `payment_method, orders, share_pct` (1 decimal), most orders first, ties by method. (b) For `order_items` show total lines, lines with a discount recorded, lines missing a discount, the average discount **ignoring NULLs** and the average **treating NULL as 0**.

**Expected output (a)**

| payment_method | orders | share_pct |
|---|---|---|
| COD | 9 | 17.30 |
| Credit Card | 9 | 17.30 |
| Net Banking | 9 | 17.30 |
| Not captured | 9 | 17.30 |
| UPI | 9 | 17.30 |
| Debit Card | 7 | 13.50 |

*(6 rows)*

**Expected output (b)**

| total_lines | discount_recorded | discount_missing | avg_ignoring_nulls | avg_nulls_as_zero |
|---|---|---|---|---|
| 110 | 86 | 24 | 9.53 | 7.45 |

*(1 row)*

<details>
<summary>Hint</summary>

`COALESCE` in both SELECT and GROUP BY for (a). For (b) compare `AVG(discount_pct)` with `AVG(COALESCE(discount_pct, 0))` and `COUNT(*)` with `COUNT(discount_pct)`.
</details>

<details>
<summary>Key insight (open after solving)</summary>

`AVG` silently skips NULLs, so 9.53 and 7.45 are both 'the average discount' depending on what NULL means. Always decide, and say, which one the business needs.
</details>


### Q9. String cleaning: customer emails  *(Medium)*

**Scenario:** The CRM export has emails with stray spaces and mixed case.

**Task:** (a) Count customers per **email domain** after cleaning (`LOWER`, `TRIM`, `SPLIT_PART`); customers without an email show `'No email'`. Columns `email_domain, customers`, most customers first, ties by domain. (b) List customers whose raw email has leading or trailing spaces: `customer_id, full_name, initials, clean_email, raw_len, clean_len`.

**Expected output (a)**

| email_domain | customers |
|---|---|
| gmail.com | 7 |
| outlook.com | 3 |
| tcs.com | 3 |
| yahoo.com | 3 |
| No email | 2 |
| infosys.com | 2 |

*(6 rows)*

**Expected output (b)**

| customer_id | full_name | initials | clean_email | raw_len | clean_len |
|---|---|---|---|---|---|
| 101 | Aarav Mehta | AM | aarav.mehta@gmail.com | 23 | 21 |
| 105 | Karthik Raja | KR | karthik.raja@gmail.com | 23 | 22 |
| 109 | Arjun Reddy | AR | arjun.reddy@outlook.com | 24 | 23 |
| 117 | Farhan Ali | FA | farhan.ali@gmail.com | 22 | 20 |

*(4 rows)*

<details>
<summary>Hint</summary>

Clean first, then split. `NULLIF(..., '')` turns an empty domain into NULL so `COALESCE` can label it. Initials: first letter of each `SPLIT_PART(full_name, ' ', n)`.
</details>

<details>
<summary>Key insight (open after solving)</summary>

Clean in one expression (`LOWER(TRIM(email))`) and reuse it. Domain counting on raw data would split `Gmail.com` and `gmail.com` into separate groups.
</details>


### Q10. Phone number standardisation (regex)  *(Hard)*

**Scenario:** The SMS vendor only accepts 10-digit Indian mobile numbers.

**Task:** (a) Classify each customer's phone as `Valid` (at least 10 digits after removing non-digits), `Invalid` (fewer than 10 digits) or `Missing` (NULL): `phone_status, customers`, most first. (b) Show the first 5 valid customers with `customer_id, raw_phone, clean_phone` where `clean_phone` is the last 10 digits.

**Expected output (a)**

| phone_status | customers |
|---|---|
| Valid | 17 |
| Missing | 2 |
| Invalid | 1 |

*(3 rows)*

**Expected output (b)**

| customer_id | raw_phone | clean_phone |
|---|---|---|
| 101 | +91-98400-12301 | 9840012301 |
| 102 | 9840012302 | 9840012302 |
| 103 | 98400 12303 | 9840012303 |
| 104 | (+91) 98400-12304 | 9840012304 |
| 105 | +91-98400-12305 | 9840012305 |

*(5 rows)*

<details>
<summary>Hint</summary>

`REGEXP_REPLACE(phone, '[^0-9]', '', 'g')` strips everything but digits; `RIGHT(digits, 10)` removes the `91` prefix. Test NULL first in the CASE.
</details>

<details>
<summary>Key insight (open after solving)</summary>

Check `IS NULL` before `LENGTH`, otherwise NULL falls into the ELSE branch. Standardise in SQL once, and every downstream report uses the same clean number.
</details>


### Q11. Shipping SLA buckets (date arithmetic)  *(Hard)*

**Scenario:** Logistics measures how quickly orders ship after they are placed.

**Task:** Bucket every order by `ship_date - order_date`: **Fast** 0-2 days, **Standard** 3-5, **Slow** 6 or more, **Not shipped** (NULL). Show `sla_bucket, orders, avg_days`, in that order.

**Expected output**

| sla_bucket | orders | avg_days |
|---|---|---|
| 1-Fast (0-2 days) | 12 | 1.50 |
| 2-Standard (3-5 days) | 18 | 4.17 |
| 3-Slow (6+ days) | 16 | 6.81 |
| 4-Not shipped | 6 | NULL |

*(4 rows)*

<details>
<summary>Hint</summary>

Date minus date gives integer days in PostgreSQL. Test `ship_date IS NULL` first in the CASE.
</details>

<details>
<summary>Key insight (open after solving)</summary>

`AVG(ship_date - order_date)` skips the NULL rows, so the 'Not shipped' bucket shows NULL, not 0. Cancelled and Placed orders both land there.
</details>


### Q12. Customer recency segments (everything together)  *(Hard)*

**Scenario:** Lifecycle marketing wants every customer's recency **as of 2026-09-30**, based on non-cancelled orders.

**Task:** (a) Per customer: `customer_id, full_name, last_order, days_since_last_order, segment` where segment is **Active** (30 days or fewer), **At risk** (31-90), **Lapsed** (more than 90) or **Never ordered**. Sort by days since last order ascending with the never-ordered last, ties by `customer_id`. (b) Count customers per segment, largest first, ties by segment name.

**Expected output (a)**

| customer_id | full_name | last_order | days_since_last_order | segment |
|---|---|---|---|---|
| 102 | Priya Nair | 2026-09-27 | 3 | Active |
| 112 | Lakshmi Menon | 2026-09-25 | 5 | Active |
| 115 | Siddharth Rao | 2026-09-23 | 7 | Active |
| 104 | Sneha Iyer | 2026-09-14 | 16 | Active |
| 113 | Rahul Verma | 2026-09-10 | 20 | Active |
| 105 | Karthik Raja | 2026-08-10 | 51 | At risk |
| 117 | Farhan Ali | 2026-08-04 | 57 | At risk |
| 107 | Vikram Singh | 2026-07-27 | 65 | At risk |
| 101 | Aarav Mehta | 2026-07-26 | 66 | At risk |
| 106 | Ananya Das | 2026-06-15 | 107 | Lapsed |
| 110 | Divya Sharma | 2026-06-11 | 111 | Lapsed |
| 109 | Arjun Reddy | 2026-06-02 | 120 | Lapsed |
| 111 | Imran Khan | 2026-06-02 | 120 | Lapsed |
| 114 | Pooja Joshi | 2026-05-04 | 149 | Lapsed |
| 103 | Rohan Gupta | 2026-04-24 | 159 | Lapsed |
| 108 | Meera Pillai | 2026-03-02 | 212 | Lapsed |
| 116 | Neha Kapoor | NULL | NULL | Never ordered |
| 118 | Tanvi Desai | NULL | NULL | Never ordered |
| 119 | Gokul Krishnan | NULL | NULL | Never ordered |
| 120 | Isha Malhotra | NULL | NULL | Never ordered |

*(20 rows)*

**Expected output (b)**

| segment | customers |
|---|---|
| Lapsed | 7 |
| Active | 5 |
| At risk | 4 |
| Never ordered | 4 |

*(4 rows)*

<details>
<summary>Hint</summary>

LEFT JOIN customers to non-cancelled orders (filter in ON), `MAX(order_date)`, then CASE on `DATE '2026-09-30' - MAX(order_date)`. `NULLS LAST` handles the sort.
</details>

<details>
<summary>Key insight (open after solving)</summary>

This combines LEFT JOIN, ON-vs-WHERE, aggregation, date arithmetic and CASE. Never-ordered customers get NULL for `MAX`, which must be tested before the day thresholds.
</details>


### Q13. New customers per month  *(Bonus (Medium))*

**Scenario:** Growth wants to know when customers first bought (non-cancelled orders).

**Task:** Show `month, new_customers` where month is the month of each customer's first non-cancelled order. Skip months with no new customers.

**Expected output**

| month | new_customers |
|---|---|
| 2026-01-01 | 4 |
| 2026-02-01 | 4 |
| 2026-03-01 | 3 |
| 2026-05-01 | 1 |
| 2026-06-01 | 1 |
| 2026-07-01 | 1 |
| 2026-09-01 | 2 |

*(7 rows)*

<details>
<summary>Hint</summary>

Derived table: `SELECT customer_id, MIN(order_date) FROM orders ... GROUP BY customer_id`, then group by month.
</details>

<details>
<summary>Key insight (open after solving)</summary>

Aggregate of an aggregate again: first-order date per customer, then count per month.
</details>


### Q14. Orders by weekday  *(Bonus (Medium))*

**Scenario:** Operations wants to staff by weekday.

**Task:** Show `iso_weekday` (1 = Monday ... 7 = Sunday) and `orders` for all orders.

**Expected output**

| iso_weekday | orders |
|---|---|
| 1 | 11 |
| 2 | 6 |
| 3 | 7 |
| 4 | 6 |
| 5 | 11 |
| 6 | 5 |
| 7 | 6 |

*(7 rows)*

<details>
<summary>Hint</summary>

`EXTRACT(ISODOW FROM order_date)`.
</details>

<details>
<summary>Key insight (open after solving)</summary>

`ISODOW` numbers Monday as 1; `DOW` numbers Sunday as 0. Pick one and label it.
</details>
