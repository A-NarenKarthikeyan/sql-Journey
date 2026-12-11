# SQL for Data Analyst Roles

A structured, hands-on documentation of my SQL preparation for **Data Analyst / Analytics Engineer** roles. Each topic is practised on a purpose-built, business-style dataset with questions of increasing difficulty, so the focus stays on solving real analyst problems rather than memorising syntax.

## Goals

- Build a strong, interview-ready foundation in SQL, from fundamentals to advanced analytics.
- Practise on realistic business scenarios (retail, supply chain, product analytics) with NULLs, duplicates and messy data.
- Keep every exercise reproducible: an `INSERT`-ready dataset, the questions, the expected output and my solution.

## Tech Stack

| Tool | Purpose |
|------|---------|
| PostgreSQL | Primary SQL dialect (PSQL syntax) |
| pgAdmin / psql | Running queries |
| GitHub | Version control and documentation |

## How Each Topic Is Structured

1. **Syntax** in PostgreSQL format
2. **Types / variants** of the concept (for example `COUNT(*)` vs `COUNT(col)`, `LIKE` vs `ILIKE`)
3. **Practice questions** with increasing difficulty, plus LeetCode / HackerRank-style problems where relevant
4. **Expected output** for every example, so results can be verified
5. **Solutions** written after attempting each question

## Roadmap

| # | Module | Status |
|---|--------|--------|
| 01 | [Basics revision](./01-basics-revision): SELECT, DISTINCT, WHERE, AND/OR/NOT, ORDER BY, LIMIT, BETWEEN, IN, LIKE, aggregate functions, GROUP BY, HAVING | Done |
| 02 | [Joins](./02-joins): INNER, LEFT, RIGHT, FULL OUTER, SELF, anti-joins | In progress |
| 03 | [Subqueries, CASE WHEN, COALESCE / NULL handling, string and date functions](./03-subqueries-case-functions) | In progress |
| 04 | [CTEs and ranking window functions](./04-ctes-and-ranking-windows): WITH, recursive CTEs, PARTITION BY, ROW_NUMBER, RANK, DENSE_RANK | In progress |
| 05 | [LEAD / LAG, running totals, moving averages and query optimisation basics](./05-lag-lead-running-totals-optimisation) | In progress |
| 06 | Advanced analytics patterns (cohorts, retention, funnels, gaps and islands) | Planned |

> The roadmap is a plan and may change as I progress.

## Repository Structure

```
sql-for-data-analyst/
├── README.md                                   <- you are here
├── datasets/
│   ├── shopsphere_retail.sql                   <- multi-table dataset (modules 02, 03, 04, 05)
│   ├── shopsphere_daily_sales.sql              <- daily sales time series (module 05)
│   └── optimisation_lab.sql                    <- 500,000-row table for EXPLAIN and indexes (module 05)
├── 01-basics-revision/
│   ├── README.md
│   ├── shopsphere_orders.sql
│   └── solutions.sql
├── 02-joins/
│   ├── practice.md
│   └── solutions.sql
├── 03-subqueries-case-functions/
│   ├── practice.md
│   └── solutions.sql
├── 04-ctes-and-ranking-windows/
│   ├── practice.md                             <- syntax refresher + 13 questions with expected output
│   └── solutions.sql
└── 05-lag-lead-running-totals-optimisation/
    ├── practice.md                             <- syntax refresher + 15 questions with expected output
    └── solutions.sql
```

## How to Run

```bash
# 1. Create a database
createdb sql_practice

# 2. Load the dataset for a module
psql -d sql_practice -f 01-basics-revision/shopsphere_orders.sql   # module 01
psql -d sql_practice -f datasets/shopsphere_retail.sql             # modules 02 to 05
psql -d sql_practice -f datasets/shopsphere_daily_sales.sql        # module 05 (LEAD/LAG, running totals)
psql -d sql_practice -f datasets/optimisation_lab.sql              # module 05 (EXPLAIN and indexes)

# 3. Start practising
psql -d sql_practice
```

## Author

**Naren Karthikeyan**: aspiring Data Analyst.
