# Module 01: SQL Basics Revision

A revision of the core SQL building blocks, practised through 12 business questions on a retail orders dataset.

## Topics Practised

| Topic | What was practised |
|-------|--------------------|
| `SELECT`, `DISTINCT` | Selecting columns, unique value combinations (city + segment) |
| `WHERE`, `AND`, `OR`, `NOT` | Multi-condition filters, operator precedence with parentheses |
| `NULL` handling | `IS NULL` / `IS NOT NULL`, why `<> 0` silently drops NULLs |
| `ORDER BY`, `LIMIT` | Multi-column sorting, tie-breaking, top-N queries |
| `BETWEEN`, `IN`, `LIKE` / `ILIKE` | Inclusive date ranges, list matching, case-insensitive pattern search |
| Aggregates | `COUNT(*)` vs `COUNT(col)`, `SUM`, `AVG`, `MIN`, `MAX`, `FILTER (WHERE ...)` |
| `GROUP BY`, `HAVING` | Grouped KPIs, filtering groups vs filtering rows, `COALESCE` for NULL groups |

## Dataset: ShopSphere India Retail Orders

File: [`shopsphere_orders.sql`](./shopsphere_orders.sql)

A single `orders` table with **60 orders** placed between **Jan and Sep 2026**, across 12 customers, 8 cities, 4 product categories and 12 products.

| Column | Description |
|--------|-------------|
| `order_id` | Primary key |
| `order_date` | Date of the order |
| `customer_id`, `customer_name` | Customer identifiers |
| `city`, `segment` | Customer location and segment (Consumer / Corporate / Home Office) |
| `product_name`, `category` | Product and its category (Electronics, Furniture, Stationery, Apparel) |
| `quantity`, `unit_price` | Units ordered and price per unit |
| `discount_pct` | Discount percentage (NULL if not recorded) |
| `payment_method` | UPI, Credit Card, Debit Card, Net Banking, COD (NULL if not recorded) |
| `order_status` | Delivered, Shipped, Cancelled, Returned |
| `ship_days` | Days taken to ship (NULL for cancelled orders) |
| `sales_rep` | Assigned sales rep (NULL if unassigned) |

**Intentional data quirks** (to practise realistic analysis): NULLs in `discount_pct`, `payment_method`, `sales_rep` and `ship_days`, plus repeat customers and products.

**Net revenue** is defined as `quantity * unit_price * (1 - COALESCE(discount_pct, 0) / 100.0)`.

## Business Questions Answered

### Warm-up
1. **Market coverage:** unique city and segment combinations that have orders.
2. **Biggest tickets:** top 5 highest-value non-cancelled orders.

### Filtering
3. **Slow logistics audit:** Delivered or Shipped orders that took 6 or more days, excluding Stationery.
4. **Discount leakage:** cancelled or returned orders that still carried a discount.
5. **Data quality check:** orders missing a payment method or sales rep.
6. **Regional furniture push:** Q2 orders in Chennai, Bengaluru and Hyderabad for desks, chairs and shelves.
7. **Name search:** customers matched by first-name and surname patterns, with order counts.

### Aggregates
8. **Delivered KPI card:** orders, units, gross and net revenue, average order value and shipping speed in one row.
9. **Revenue leakage rate:** percentage of orders that were cancelled or returned.

### GROUP BY and HAVING
10. **Category scorecard:** orders, units and net revenue per category.
11. **Premium repeat buyers:** customers with 4 or more orders and average net order value above 20,000.
12. **Sales rep scorecard:** orders, lost orders, lost % and delivered revenue per rep, with unassigned orders handled via `COALESCE`.

**Bonus:** monthly Delivered revenue, keeping only months above 200,000.

All query results were checked against the expected outputs.

## Key Takeaways

- `COUNT(*)` counts rows, while `COUNT(col)` skips NULLs, which changes KPIs such as "orders with a discount".
- `<>` and `NOT IN` never match NULLs, so use `IS NULL` explicitly.
- `WHERE` filters rows before grouping and `HAVING` filters groups after aggregation.
- Group by the full expression (or position) when grouping on a derived value such as a month.
- Handle NULL groups deliberately with `COALESCE`, or they appear as a blank group.

## How to Run

```bash
psql -d sql_practice -f shopsphere_orders.sql
```
