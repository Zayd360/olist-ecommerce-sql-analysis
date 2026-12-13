# Brazilian E-Commerce — SQL Portfolio Project

**What Olist is:** Olist is a Brazilian marketplace that lets small sellers sell on big channels (like a Shopify for Brazil). This project answers 15 business questions a data analyst at Olist would actually be asked — about revenue, customers, delivery, reviews and sellers — using SQL on the real public dataset. **PostgreSQL 16 is the main version** (`postgres/`): the 10 original questions ported, plus 5 more — cohort retention, time-to-second-order, RFM and Pareto. The original SQLite version is still here too.

**Dataset:** Brazilian E-Commerce Public Dataset by Olist (100k orders, Sep 2016 – Oct 2018), downloaded directly from the official Olist GitHub repo. Currency is Brazilian Real (R$).

## Key findings

- **Total revenue: R$ 15,422,461.77 across 96,478 delivered orders.** Peak month was November 2017 (R$ 1,153,528.05); cumulative revenue crossed R$ 1M in April 2017 and R$ 10M in March 2018.
- **Top category: health_beauty (R$ 1,233,131.72)**, ahead of watches_gifts and bed_bath_table. Everyday goods beat electronics.
- **São Paulo is 37.4% of all revenue** (R$ 5,770,266.19, 40,500 orders) — but has the lowest average order value in the top 10 (R$ 142.48). Bahia has the highest AOV (R$ 181.59).
- **Credit card rules payments: 77% of orders, 78.5% of revenue, 3.5 installments on average.** Boleto is 20% of orders; debit card is barely used (1.5%).
- **Delivery: 12.6 days on average, 8.1% late.** Worst state is Maranhão (21.6 days, 19.7% late); best is Paraná (12.0 days, 5.0% late).
- **Reviews average 4.09/5**, but office_furniture is the worst category (3.49, with 21% one-star reviews).
- **Only 3.0% of customers ever order twice** — yet they bring 5.6% of revenue. Retention is the growth lever.
- **Revenue is not concentrated:** the top seller takes just 1.72%; the top 10 together take 13.27%, and ~3,085 other sellers share the remaining 86.73%.
- **Cohort retention is near zero (PostgreSQL Q12):** in every monthly cohort, only 0.2–0.7% of customers order again the next month, and 0.1–0.4% are still ordering 3–6 months later. Repeat buying is rare *and* slow.
- **But repeat buyers who do return, return fast (Q13):** median 29 days to the second order (mean 81.2 — a long tail); 50.4% are back within 30 days, 68.1% within 90. The first month after a first order is the window to win a repeat buyer.
- **Only 782 champions (Q14):** 0.8% of customers are repeat + recent buyers (1.7% of revenue). Another 1,258 repeat buyers (1.3%) have gone quiet — avg 401 days since their last order — and hold 2.5% of revenue. They are the cheapest retention win.
- **No category dominates (Q15):** the top category is 9.3% of product revenue; the top 3 together are 25.9%, the top 15 are 76.3%.
- **Growth is real but lumpy (Q11):** November 2017 jumped +53.6% month-over-month (Black Friday); the 3-month moving average settled around R$ 1.0–1.1M/month in 2018. Ignore the January 2017 MoM figure (+649,979.9%) — December 2016 had a single R$ 19.62 delivered order, so the percentage is an artifact, not growth.

Full numbers per question: see [`results/results.md`](results/results.md).

## The 10 questions

1. Revenue, order count and average order value by year-month (trend)
2. Top 10 product categories by revenue
3. Top 10 states by revenue, with average order value
4. Payment method mix: share of orders and revenue by payment type, plus average installments
5. Delivery performance: average delivery days and % of late deliveries, by state
6. Review scores: distribution and average by product category (worst 5)
7. Repeat customers: how many ordered more than once, and their share of revenue
8. Monthly running total of revenue (window function)
9. Top 3 products by revenue within each of the top 5 categories (RANK)
10. Seller concentration: top 10 sellers by revenue vs all the rest

## The 5 PostgreSQL-only questions

These exist only in `postgres/` — they use the features SQLite makes painful to show well (`LAG`, `PERCENTILE_CONT`, `NTILE`, full cohort analysis). All 10 SQLite checks were re-run against PostgreSQL and match to the cent (see `postgres/verify_pg.sql` — 10/10 PASS).

11. Monthly growth: month-over-month change (`LAG`), running total, 3-month moving average
12. Cohort analysis: first-purchase month per customer, retention at months 1 / 2 / 3 / 6 / 12
13. Time to second order: average vs median gap (`PERCENTILE_CONT`), % back within 30 / 90 days
14. RFM segmentation: recency quartiles (`NTILE`) + explicit repeat/one-time bands, revenue per segment
15. Category Pareto: cumulative share of revenue by category (`SUM() OVER`)

## SQL skills demonstrated

Joins (including multi-table joins), `GROUP BY` / `HAVING`, CTEs, window functions (`SUM() OVER`, `RANK()`, `LAG()`, `NTILE()`, `PERCENTILE_CONT`, moving averages), subqueries, `CASE`, date functions (`strftime`, `julianday` in SQLite; `TO_CHAR`, `DATE_TRUNC`, `EXTRACT(EPOCH …)` in PostgreSQL), conditional aggregation, `COALESCE` for missing values.

## Schema

| Table | Rows | What it holds |
|---|---|---|
| orders | 99,441 | One row per order: status, timestamps, customer |
| order_items | 112,650 | One row per item in an order: product, seller, price, freight |
| payments | 103,886 | One row per payment: type, installments, value |
| customers | 99,441 | Customer id, unique id, city, state |
| products | 32,951 | Product id, category (Portuguese), size/weight |
| reviews | 99,224 | Review id, order, score 1–5, comment |
| sellers | 3,095 | Seller id, city, state |
| category_translation | 71 | Portuguese category name → English |

Convention: "revenue" = `SUM(payments.payment_value)` for **delivered** orders only. Category and seller revenue use `order_items.price` (product revenue, excluding freight) for delivered orders.

## How to run

### PostgreSQL 16 (main version)

```bash
bash postgres/load_pg.sh                    # create db `olist`, load the 8 CSVs
psql -U postgres -d olist -f postgres/analysis_pg.sql            # Q1–Q10, ported
psql -U postgres -d olist -f postgres/analysis_pg_advanced.sql   # Q11–Q15, new
psql -U postgres -d olist -f postgres/verify_pg.sql              # 10 checks vs SQLite
python3 postgres/run_pg.py                  # run everything, save CSVs to postgres/results/
```

Verified on PostgreSQL 16.2. The loader uses `\copy`, so it works with any local PostgreSQL — no extensions needed.

### SQLite (original)

```bash
sqlite3 ecommerce.db < analysis.sql        # run all 10 queries
```

Or open `ecommerce.db` in [DB Browser for SQLite](https://sqlitebrowser.org/) and run the queries from `analysis.sql` one by one. To rebuild the database from the CSVs: `python3 load_data.py`. To re-run all queries and regenerate the result CSVs: `python3 run_queries.py`.

### Data quirks found while loading into PostgreSQL

SQLite's loose typing hid two things that real types caught:

- **`review_id` is not unique.** 789 review ids appear more than once, attached to different orders (e.g. `3242cc30…` belongs to two different orders). The `reviews` table therefore has no primary key on `review_id` — enforcing one would silently drop real rows and change the review counts.
- **Money is exact in PostgreSQL, float in SQLite.** `payment_value` is `NUMERIC(10,2)` here vs `REAL` in SQLite. All headline totals still match to the cent (total revenue R$ 15,422,461.77 in both), which is the point of `verify_pg.sql`.

## Files

- `analysis.sql` — the 10 numbered, commented queries (SQLite)
- `schema.sql` — `CREATE TABLE` statements for all 8 tables (SQLite)
- `ecommerce.db` — SQLite database (68 MB)
- `data/` — the 8 source CSVs from Olist
- `results/` — `q01.csv` … `q10.csv` (actual query output) + `results.md`
- `load_data.py`, `run_queries.py` — build / run helpers (SQLite)
- `postgres/` — the PostgreSQL version:
  - `schema_pg.sql` — tables with real types (`TIMESTAMP`, `NUMERIC`, PKs/FKs, indexes)
  - `load_pg.sh` — creates the `olist` database and bulk-loads the CSVs with `\copy`
  - `analysis_pg.sql` — Q1–Q10 ported to PostgreSQL
  - `analysis_pg_advanced.sql` — Q11–Q15: growth, cohorts, time-to-second-order, RFM, Pareto
  - `verify_pg.sql` — 10 checks proving PostgreSQL matches the SQLite numbers
  - `run_pg.py` — runs all 15 queries and saves `results/pg_q01.csv` … `pg_q15.csv`
  - `results/` — the PostgreSQL query outputs

## Tools

PostgreSQL 16, SQLite, SQL, Python (pandas + sqlite3, only for loading the CSVs and saving results).
