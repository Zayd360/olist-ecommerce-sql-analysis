# Brazilian E-Commerce — SQL Portfolio Project

**What Olist is:** Olist is a Brazilian marketplace that lets small sellers sell on big channels (like a Shopify for Brazil). This project answers 10 business questions a data analyst at Olist would actually be asked — about revenue, customers, delivery, reviews and sellers — using only SQL on the real public dataset.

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

## SQL skills demonstrated

Joins (including multi-table joins), `GROUP BY` / `HAVING`, CTEs, window functions (`SUM() OVER`, `RANK()`), subqueries, `CASE`, date functions (`strftime`, `julianday`), conditional aggregation, `COALESCE` for missing values.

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

```bash
sqlite3 ecommerce.db < analysis.sql        # run all 10 queries
```

Or open `ecommerce.db` in [DB Browser for SQLite](https://sqlitebrowser.org/) and run the queries from `analysis.sql` one by one. To rebuild the database from the CSVs: `python3 load_data.py`. To re-run all queries and regenerate the result CSVs: `python3 run_queries.py`.

## Files

- `analysis.sql` — the 10 numbered, commented queries
- `schema.sql` — `CREATE TABLE` statements for all 8 tables
- `ecommerce.db` — SQLite database (68 MB)
- `data/` — the 8 source CSVs from Olist
- `results/` — `q01.csv` … `q10.csv` (actual query output) + `results.md`
- `load_data.py`, `run_queries.py` — build / run helpers

## Tools

SQLite, SQL, Python (pandas + sqlite3, only for loading the CSVs and saving results).
