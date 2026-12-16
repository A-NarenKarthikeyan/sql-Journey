### Query optimisation basics
| Tool | Purpose |
|------|---------|
| `EXPLAIN query` | show the plan **without** running it |
| `EXPLAIN ANALYZE query` | **run** the query and show actual rows and time (wrap `INSERT/UPDATE/DELETE` in `BEGIN ... ROLLBACK`) |
| `EXPLAIN (ANALYZE, BUFFERS)` | adds I/O detail |
 
| Plan node | Meaning |
|-----------|---------|
| `Seq Scan` | reads the whole table |
| `Index Scan` | follows an index, then reads table rows |
| `Index Only Scan` | answers from the index alone (needs a covering index and a vacuumed table) |
| `Bitmap Index Scan` + `Bitmap Heap Scan` | collects matching row locations first, then reads them in order (many matches) |
| `Nested Loop` / `Hash Join` / `Merge Join` | join strategies |
 
Rules of thumb:
- **Filter on bare columns.** A function on the column (`TO_CHAR(order_date, ...)`, `LOWER(email)`, `col + 0`) makes the filter non-**sargable**, so a plain index on the column cannot be used. Rewrite as a range, or build an expression index.
- **Select only the columns you need.** `SELECT *` fetches wide rows and prevents index-only scans.
- **An index is a trade-off:** it speeds reads and slows writes, and it uses disk space. A tiny table is better off with a sequential scan, so the planner may ignore your index there.
- **Composite index `(a, b)`** helps filters on `a` and on `a` + `b`, but not on `b` alone.
- **Keep statistics fresh** with `ANALYZE`; the planner chooses plans from them.
- Prefer `EXISTS` to `IN (subquery)` on large data when you only need existence, and always `LIMIT` exploratory queries.
