# Module 02 (Part A): Joins

All join types, practised on realistic retail questions: **INNER, LEFT, RIGHT, FULL OUTER, SELF and anti-joins**.

> Rules of this sheet: write your own query first, compare with the expected output, then open the *Key insight*. Use semicolons, and write out every filter the question asks for.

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

Two tiny tables make the behaviour of each join obvious. Every example below runs after this prefix (`a.id = {1,2,3}`, `b.id = {2,3,4}`):

```sql
WITH a(id) AS (VALUES (1),(2),(3)),
     b(id) AS (VALUES (2),(3),(4))
```

### Join types at a glance
| Join | Keeps | Unmatched side shows |
|------|-------|----------------------|
| `INNER JOIN` | only matching rows | (dropped) |
| `LEFT JOIN` | all rows of the left table | NULL for right columns |
| `RIGHT JOIN` | all rows of the right table | NULL for left columns |
| `FULL OUTER JOIN` | all rows of both tables | NULL on whichever side is missing |
| `CROSS JOIN` | every combination | n/a |
| Self join | a table joined to itself via aliases | depends on INNER / LEFT |
| Anti-join | rows of the left table with **no** match | n/a |

```sql
-- INNER: matching rows only
SELECT a.id AS a_id, b.id AS b_id FROM a INNER JOIN b ON a.id = b.id ORDER BY 1;
```
| a_id | b_id |
|---|---|
| 2 | 2 |
| 3 | 3 |

*(2 rows)*

```sql
-- LEFT: all of a
SELECT a.id AS a_id, b.id AS b_id FROM a LEFT JOIN b ON a.id = b.id ORDER BY 1;
```
| a_id | b_id |
|---|---|
| 1 | NULL |
| 2 | 2 |
| 3 | 3 |

*(3 rows)*

```sql
-- RIGHT: all of b
SELECT a.id AS a_id, b.id AS b_id FROM a RIGHT JOIN b ON a.id = b.id ORDER BY 2;
```
| a_id | b_id |
|---|---|
| 2 | 2 |
| 3 | 3 |
| NULL | 4 |

*(3 rows)*

```sql
-- FULL OUTER: everything from both
SELECT a.id AS a_id, b.id AS b_id FROM a FULL OUTER JOIN b ON a.id = b.id ORDER BY COALESCE(a.id, b.id);
```
| a_id | b_id |
|---|---|
| 1 | NULL |
| 2 | 2 |
| 3 | 3 |
| NULL | 4 |

*(4 rows)*

### Self join (employee and their manager)
```sql
SELECT e.emp_name AS employee, m.emp_name AS manager
FROM employees e LEFT JOIN employees m ON m.emp_id = e.manager_id
ORDER BY e.emp_id LIMIT 3;
```
| employee | manager |
|---|---|
| Ramesh Iyer | NULL |
| Sunita Rao | Ramesh Iyer |
| Anil Kumar | Ramesh Iyer |

*(3 rows)*

### Three ways to write an anti-join (rows in `a` with no match in `b`)
```sql
-- 1) LEFT JOIN ... IS NULL  (test the PRIMARY KEY of the right table, not the join column)
SELECT a.id FROM a LEFT JOIN b ON b.id = a.id WHERE b.id IS NULL;
-- 2) NOT EXISTS
SELECT a.id FROM a WHERE NOT EXISTS (SELECT 1 FROM b WHERE b.id = a.id);
-- 3) NOT IN  (dangerous when the subquery can return NULL)
SELECT a.id FROM a WHERE a.id NOT IN (SELECT id FROM b);
```
Expected output of each: 

| id |
|---|
| 1 |

*(1 row)*

**The NOT IN trap:** if `b` contains a NULL (`VALUES (2),(3),(NULL)`), `a.id NOT IN (SELECT id FROM b)` returns **0 rows**, because `1 <> NULL` is unknown, not true.

### ON vs WHERE in a LEFT JOIN
A filter on the right table placed in `WHERE` turns the LEFT JOIN into an INNER JOIN. Put it in `ON` when you still want unmatched left rows.

### Fan-out
Joining a parent to two child tables multiplies rows (orders x items x payments). Aggregate each child **before** joining, or use `COUNT(DISTINCT ...)`.

## 3. Practice questions

### Q1. Revenue by customer city  *(Medium)*

**Scenario:** The regional head wants to know which cities drive revenue.

**Task:** Join `customers`, `orders` and `order_items`. For all orders that are **not Cancelled**, show each city's number of **orders** and **net revenue**. Highest revenue first, ties by city.
Columns: `city, orders, net_revenue`.

**Expected output**

| city | orders | net_revenue |
|---|---|---|
| Bengaluru | 11 | 331520.00 |
| Delhi | 7 | 277155.00 |
| Chennai | 12 | 270210.00 |
| Pune | 4 | 195360.00 |
| Hyderabad | 5 | 122420.50 |
| Mumbai | 7 | 98767.50 |
| Kolkata | 2 | 98650.00 |
| Kochi | 1 | 14090.00 |

*(8 rows)*

<details>
<summary>Hint</summary>

An order has several items, so `COUNT(*)` counts lines. Count distinct orders.
</details>

<details>
<summary>Key insight (open after solving)</summary>

Every join to `order_items` repeats the order row once per line. `COUNT(DISTINCT o.order_id)` gives orders; `SUM` of line values is still correct because it is summed at line level.
</details>


### Q2. The category report that does not add up  *(Medium)*

**Scenario:** Finance says the category report totals less than the company's total revenue.

**Task:** (a) Build the category report with INNER JOINs: `category_name, units, net_revenue` for non-cancelled orders, highest revenue first.
(b) Total net revenue of non-cancelled orders is **1408173.00**, but your report adds up to less. Fix the query so the missing revenue appears as `'Uncategorised'`.

**Expected output (a) INNER JOIN version**

| category_name | units | net_revenue |
|---|---|---|
| Electronics | 43 | 924470.00 |
| Furniture | 34 | 404460.00 |
| Apparel | 22 | 57720.00 |
| Stationery | 43 | 14373.00 |

*(4 rows)*

**Expected output (b) fixed version**

| category | units | net_revenue |
|---|---|---|
| Electronics | 43 | 924470.00 |
| Furniture | 34 | 404460.00 |
| Apparel | 22 | 57720.00 |
| Stationery | 43 | 14373.00 |
| Uncategorised | 8 | 7150.00 |

*(5 rows)*

<details>
<summary>Hint</summary>

Which product has a NULL `category_id`? What does an INNER JOIN do with it? You also need `COALESCE`.
</details>

<details>
<summary>Key insight (open after solving)</summary>

INNER JOIN silently drops rows without a match. Totals that don't reconcile are the classic symptom. Use LEFT JOIN from the fact side (`order_items`) to the dimension (`categories`) and label the NULLs.
</details>


### Q3. Customer spend, including zero  *(Medium)*

**Scenario:** CRM wants a list of **every** customer with their order count and spend so inactive customers are visible too.

**Task:** Show `customer_id, full_name, city, orders, net_spend` for all customers. Only non-cancelled orders count. Customers with no qualifying orders must appear with `0`. Highest spend first, ties by `customer_id`.

**Expected output**

| customer_id | full_name | city | orders | net_spend |
|---|---|---|---|---|
| 112 | Lakshmi Menon | Bengaluru | 7 | 248700.00 |
| 103 | Rohan Gupta | Delhi | 3 | 135020.00 |
| 110 | Divya Sharma | Pune | 3 | 121830.00 |
| 102 | Priya Nair | Chennai | 4 | 104746.00 |
| 107 | Vikram Singh | Delhi | 3 | 99655.00 |
| 106 | Ananya Das | Kolkata | 2 | 98650.00 |
| 117 | Farhan Ali | Chennai | 3 | 89614.00 |
| 104 | Sneha Iyer | Bengaluru | 4 | 82820.00 |
| 101 | Aarav Mehta | Mumbai | 5 | 75850.00 |
| 105 | Karthik Raja | Chennai | 5 | 75850.00 |
| 109 | Arjun Reddy | Hyderabad | 3 | 74948.00 |
| 114 | Pooja Joshi | Pune | 1 | 73530.00 |
| 115 | Siddharth Rao | Hyderabad | 2 | 47472.50 |
| 113 | Rahul Verma | Delhi | 1 | 42480.00 |
| 111 | Imran Khan | Mumbai | 2 | 22917.50 |
| 108 | Meera Pillai | Kochi | 1 | 14090.00 |
| 116 | Neha Kapoor | Mumbai | 0 | 0.00 |
| 118 | Tanvi Desai | Ahmedabad | 0 | 0.00 |
| 119 | Gokul Krishnan | Coimbatore | 0 | 0.00 |
| 120 | Isha Malhotra | Delhi | 0 | 0.00 |

*(20 rows)*

<details>
<summary>Hint</summary>

The status filter is on `orders`, the right table. Where must it go so the zero-order customers survive? Use `COUNT(DISTINCT o.order_id)` and `COALESCE` on the sum.
</details>

<details>
<summary>Key insight (open after solving)</summary>

Filter on the right table in `WHERE` and the LEFT JOIN becomes an INNER JOIN, and the zero-order customers vanish. Put the condition in `ON`.
</details>


### Q4. Dead stock report  *(Medium-Hard)*

**Scenario:** Merchandising wants products that sold **fewer than 10 units** in non-cancelled orders, **including products that never sold**.

**Task:** Show `product_id, product_name, units_sold` (0 for never sold), lowest units first, ties by `product_id`.

**Expected output**

| product_id | product_name | units_sold |
|---|---|---|
| 5 | Smart Watch Z | 0 |
| 9 | Sofa 3-Seater | 0 |
| 15 | Denim Jacket | 0 |
| 7 | Standing Desk | 5 |
| 1 | Laptop Pro 14 | 8 |
| 4 | Smartphone X | 8 |
| 16 | Gift Card | 8 |
| 12 | Desk Organizer | 9 |
| 13 | Running Shoes | 9 |

*(9 rows)*

<details>
<summary>Hint</summary>

Cancelled lines must not count, and never-sold products must still show. A plain `LEFT JOIN orders ... AND status <> 'Cancelled'` still keeps the cancelled *items*. Try joining items to orders inside a subquery first, then LEFT JOIN that to products.
</details>

<details>
<summary>Key insight (open after solving)</summary>

With `products LEFT JOIN order_items LEFT JOIN orders ON ... AND status <> 'Cancelled'` the item rows survive even when the order is filtered out, so cancelled units leak into the sum (Standing Desk would show 6 instead of 5). Pre-filter the items with a subquery, a nested join `LEFT JOIN (order_items oi JOIN orders o ON ...) ON ...`, or `SUM(CASE WHEN o.order_id IS NOT NULL THEN quantity END)`.
</details>


### Q5. RIGHT JOIN: the category catalogue  *(Medium)*

**Scenario:** Merchandising wants every category, even empty ones, with product count and average price.

**Task:** Using a **RIGHT JOIN** from `products` to `categories`, show `category_name, products, avg_price`, ordered by `category_id`. Then rewrite the same query as a LEFT JOIN.

**Expected output**

| category_name | products | avg_price |
|---|---|---|
| Electronics | 5 | 26080.00 |
| Furniture | 4 | 21075.00 |
| Stationery | 3 | 393.33 |
| Apparel | 3 | 3066.67 |
| Home Appliances | 0 | NULL |
| Toys | 0 | NULL |

*(6 rows)*

<details>
<summary>Hint</summary>

`COUNT(p.product_id)` ignores NULLs; `COUNT(*)` would show 1 for empty categories.
</details>

<details>
<summary>Key insight (open after solving)</summary>

A RIGHT JOIN is just a LEFT JOIN with the tables swapped. Most teams standardise on LEFT JOIN for readability. Note the uncategorised Gift Card is not shown here, because it matches no category.
</details>


### Q6. Payment reconciliation (FULL OUTER JOIN)  *(Hard)*

**Scenario:** Finance reconciles orders against the payment gateway feed. Orders that are Cancelled or Placed are not expected to have payments.

**Task:** Compare `orders` (excluding Cancelled and Placed) with `payments`. Classify each order id as `Matched`, `Unpaid order` (no payment) or `Orphan payment` (payment whose order does not exist). Show `recon_status, records, order_value, paid_value`, ordered by `recon_status`. `order_value` is the net revenue of the order's items, `paid_value` the sum of payments.

**Expected output**

| recon_status | records | order_value | paid_value |
|---|---|---|---|
| Matched | 42 | 1173918.00 | 1173918.00 |
| Orphan payment | 3 | 0.00 | 27298.00 |
| Unpaid order | 4 | 209524.00 | 0.00 |

*(3 rows)*

Rows to investigate (for your own check):

| order_id | recon_status | paid |
|---|---|---|
| 1023 | Unpaid order | NULL |
| 1027 | Unpaid order | NULL |
| 1033 | Unpaid order | NULL |
| 1040 | Unpaid order | NULL |
| 2001 | Orphan payment | 1499.00 |
| 2002 | Orphan payment | 25000.00 |
| 2003 | Orphan payment | 799.00 |

*(7 rows)*

<details>
<summary>Hint</summary>

Some orders were paid in two instalments, so aggregate `payments` per order **before** the FULL JOIN. Classify with CASE on which side is NULL.
</details>

<details>
<summary>Key insight (open after solving)</summary>

Without pre-aggregating, 5 split-paid orders appear twice and 'Matched' shows 47 rows instead of 42. FULL OUTER JOIN is the reconciliation tool: the NULL side tells you what is missing. Here the orphan payments have no order value, so `order_value` is 0.
</details>


### Q7. Org chart with a SELF JOIN  *(Medium)*

**Scenario:** HR wants every employee next to their manager's name and title.

**Task:** Show `employee, job_title, manager, manager_title`, ordered by `emp_id`. The CEO has no manager: show `'No manager'` in the manager column.

**Expected output**

| employee | job_title | manager | manager_title |
|---|---|---|---|
| Ramesh Iyer | CEO | No manager | NULL |
| Sunita Rao | VP Sales | Ramesh Iyer | CEO |
| Anil Kumar | VP Operations | Ramesh Iyer | CEO |
| Nisha Patel | Sales Executive | Sunita Rao | VP Sales |
| Rahul Sen | Sales Executive | Sunita Rao | VP Sales |
| Tarun Bose | Sales Executive | Sunita Rao | VP Sales |
| Pooja Nambiar | Sales Executive | Sunita Rao | VP Sales |
| Deepa Menon | Logistics Lead | Anil Kumar | VP Operations |
| Suresh Babu | Warehouse Associate | Deepa Menon | Logistics Lead |
| Kavya Reddy | Warehouse Associate | Deepa Menon | Logistics Lead |

*(10 rows)*

<details>
<summary>Hint</summary>

Join `employees` to itself with two aliases; the CEO only survives a LEFT JOIN.
</details>

<details>
<summary>Key insight (open after solving)</summary>

A self join treats one table as two roles (employee and manager). An INNER JOIN would silently drop the CEO.
</details>


### Q8. Referral programme analysis  *(Hard)*

**Scenario:** Growth wants to understand the referral network (`customers.referred_by` points to another customer).

**Task:** (a) List referrals where referrer and referred customer live in **different cities**: `referrer, referrer_city, referred, referred_city`, ordered by referrer then referred.
(b) Which customers referred **2 or more** people? Show `referrer, customers_referred`, highest first, ties by name.

**Expected output (a)**

| referrer | referrer_city | referred | referred_city |
|---|---|---|---|
| Aarav Mehta | Mumbai | Divya Sharma | Pune |
| Aarav Mehta | Mumbai | Rohan Gupta | Delhi |
| Karthik Raja | Chennai | Gokul Krishnan | Coimbatore |
| Priya Nair | Chennai | Sneha Iyer | Bengaluru |
| Sneha Iyer | Bengaluru | Arjun Reddy | Hyderabad |

*(5 rows)*

**Expected output (b)**

| referrer | customers_referred |
|---|---|
| Aarav Mehta | 3 |
| Karthik Raja | 2 |
| Priya Nair | 2 |
| Sneha Iyer | 2 |

*(4 rows)*

<details>
<summary>Hint</summary>

Same table twice: `c` is the referred customer, `r` is the referrer (`r.customer_id = c.referred_by`).
</details>

<details>
<summary>Key insight (open after solving)</summary>

In a self join the foreign key and the primary key live in the same table. Naming the aliases by role (`referrer`, `referred`) avoids most mistakes. In (b) group by the referrer's **primary key**.
</details>


### Q9. Anti-join: customers who never ordered  *(Medium)*

**Scenario:** Marketing wants a win-back list of registered customers with no orders at all.

**Task:** Show `customer_id, full_name, city` for customers with no row in `orders`, ordered by `customer_id`. Solve it with a LEFT JOIN anti-join, then with NOT EXISTS.

**Expected output**

| customer_id | full_name | city |
|---|---|---|
| 116 | Neha Kapoor | Mumbai |
| 118 | Tanvi Desai | Ahmedabad |
| 119 | Gokul Krishnan | Coimbatore |
| 120 | Isha Malhotra | Delhi |

*(4 rows)*

<details>
<summary>Hint</summary>

After the LEFT JOIN, which column of `orders` is guaranteed to be non-NULL for a real match?
</details>

<details>
<summary>Key insight (open after solving)</summary>

Test the right table's **primary key** (`o.order_id IS NULL`), not the shared join column. The join column can be NULL for other reasons, and the PK test is unambiguous.
</details>


### Q10. Anti-join and the NOT IN trap  *(Hard)*

**Scenario:** The referral team wants customers who have **never referred anyone**.

**Task:** Show `customer_id, full_name`, ordered by `customer_id`. Then run the `NOT IN (SELECT referred_by FROM customers)` version and explain why it returns something different.

**Expected output**

| customer_id | full_name |
|---|---|
| 106 | Ananya Das |
| 108 | Meera Pillai |
| 111 | Imran Khan |
| 112 | Lakshmi Menon |
| 114 | Pooja Joshi |
| 115 | Siddharth Rao |
| 116 | Neha Kapoor |
| 117 | Farhan Ali |
| 118 | Tanvi Desai |
| 119 | Gokul Krishnan |
| 120 | Isha Malhotra |

*(11 rows)*

`NOT IN` version, for comparison:

| wrong_count |
|---|
| 0 |

*(1 row)*

<details>
<summary>Hint</summary>

`referred_by` contains NULLs for organic customers. What does `x NOT IN (..., NULL)` evaluate to?
</details>

<details>
<summary>Key insight (open after solving)</summary>

One NULL in the NOT IN list makes the predicate unknown for every row, so the result is empty. Use `NOT EXISTS` or a LEFT JOIN anti-join, or filter `WHERE referred_by IS NOT NULL` inside the subquery.
</details>


### Q11. Lapsed customers  *(Hard)*

**Scenario:** Retention wants customers who bought in **H1 2026 (Jan-Jun)** but have **no non-cancelled order in Q3 (Jul-Sep)**.

**Task:** Show `customer_id, full_name, city, last_h1_order`, most recent first, ties by `customer_id`.

**Expected output**

| customer_id | full_name | city | last_h1_order |
|---|---|---|---|
| 106 | Ananya Das | Kolkata | 2026-06-15 |
| 110 | Divya Sharma | Pune | 2026-06-11 |
| 109 | Arjun Reddy | Hyderabad | 2026-06-02 |
| 111 | Imran Khan | Mumbai | 2026-06-02 |
| 114 | Pooja Joshi | Pune | 2026-05-04 |
| 103 | Rohan Gupta | Delhi | 2026-04-24 |
| 108 | Meera Pillai | Kochi | 2026-03-02 |

*(7 rows)*

<details>
<summary>Hint</summary>

Anti-join with a date window: put the Q3 conditions in the `ON` clause of the LEFT JOIN, then test the right table's primary key for NULL.
</details>

<details>
<summary>Key insight (open after solving)</summary>

The same ON-vs-WHERE rule as Q3, now used for an anti-join. Both windows exclude Cancelled orders. Customers who never ordered in H1 at all are correctly absent because of the INNER JOIN to the H1 orders.
</details>


### Q12. Sales rep scorecard  *(Hard)*

**Scenario:** The VP Sales wants every Sales Executive with their manager and results, including reps with no sales.

**Task:** For employees whose `job_title = 'Sales Executive'`, show `rep, manager, orders, net_revenue`. Count only orders that are **not Cancelled or Returned**. Reps with no qualifying orders show `0`. Highest revenue first, ties by rep name.

**Expected output**

| rep | manager | orders | net_revenue |
|---|---|---|---|
| Nisha Patel | Sunita Rao | 16 | 333512.00 |
| Rahul Sen | Sunita Rao | 11 | 305656.00 |
| Tarun Bose | Sunita Rao | 9 | 238377.50 |
| Pooja Nambiar | Sunita Rao | 0 | 0.00 |

*(4 rows)*

<details>
<summary>Hint</summary>

Self join for the manager, then LEFT JOIN orders with the status filter in ON, then LEFT JOIN order_items. Count distinct orders.
</details>

<details>
<summary>Key insight (open after solving)</summary>

Four tables, three LEFT JOINs: each one must preserve the left side. Pooja Nambiar (hired Aug 2026) has no orders and only survives because the join chain is LEFT all the way.
</details>


### Q13. Revenue vs paid: beware the fan-out  *(Bonus (Hard))*

**Scenario:** Finance wants customers with **outstanding** money on **Delivered** orders.

**Task:** For Delivered orders, show customers where revenue minus payments is above 0: `full_name, revenue, paid, outstanding`, largest outstanding first, ties by name.

**Expected output**

| full_name | revenue | paid | outstanding |
|---|---|---|---|
| Farhan Ali | 89614.00 | 16840.00 | 72774.00 |
| Ananya Das | 98650.00 | 27000.00 | 71650.00 |
| Karthik Raja | 75850.00 | 38450.00 | 37400.00 |
| Divya Sharma | 28230.00 | 530.00 | 27700.00 |

*(4 rows)*

<details>
<summary>Hint</summary>

Aggregate order items per customer and payments per customer in **separate** subqueries, then join the two results.
</details>

<details>
<summary>Key insight (open after solving)</summary>

Joining orders to both items and payments in one query repeats each item once per payment and each payment once per item. For example, the naive version shows Rohan Gupta's revenue as 201660.00 instead of the true 134220.00.
</details>
