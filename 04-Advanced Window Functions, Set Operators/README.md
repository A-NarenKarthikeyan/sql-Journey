## 1. Syntax 
 
### NTILE, PERCENT_RANK, CUME_DIST
```sql
NTILE(n)        OVER (ORDER BY x)   -- split the ordered rows into n buckets of (almost) equal SIZE
PERCENT_RANK()  OVER (ORDER BY x)   -- (rank - 1) / (rows - 1): 0 for the lowest, 1 for the highest
CUME_DIST()     OVER (ORDER BY x)   -- share of rows with a value <= the current one: (0, 1]

### Percentiles and the median
```sql
PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY x)   -- interpolates between values (the true median)
PERCENTILE_DISC(0.5) WITHIN GROUP (ORDER BY x)   -- returns an actual value from the data
```
### FIRST_VALUE, LAST_VALUE, NTH_VALUE and the frame trap
```sql
FIRST_VALUE(x) OVER (PARTITION BY g ORDER BY d)
LAST_VALUE(x)  OVER (PARTITION BY g ORDER BY d ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING)
NTH_VALUE(x, 2) OVER (...)
### Set operators
| Operator | Returns | Duplicates |
|----------|---------|------------|
| `UNION` | rows in either query | removed |
| `UNION ALL` | rows in either query | **kept** (faster) |
| `INTERSECT` | rows in both | removed |
| `EXCEPT` | rows in the first but not the second | removed (**order matters**) |

### STRING_AGG and FILTER
```sql
STRING_AGG(DISTINCT col, ', ' ORDER BY col)          -- one comma-separated cell per group
COUNT(*) FILTER (WHERE status = 'Delivered')         -- conditional aggregate, cleaner than CASE
