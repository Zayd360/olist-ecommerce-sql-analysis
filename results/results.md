# Results — key number from each query

All figures from real runs against `ecommerce.db` (Olist data, delivered orders only unless stated). Full outputs in `q01.csv` … `q10.csv`. Currency: Brazilian Real (R$).

## Q1 — Monthly revenue trend
- **Total revenue: R$ 15,422,461.77 across 96,478 delivered orders** (Sep 2016 – Aug 2018; no delivered orders after Aug 2018 — the Sep–Oct 2018 orders were still in transit/cancelled at snapshot time).
- Overall average order value: **R$ 159.85**.
- **Peak month: November 2017 — R$ 1,153,528.05** (Black Friday month in Brazil). Revenue grew from R$ 46,566.71 (Oct 2016) to ~R$ 1M/month through 2018.

## Q2 — Top 10 product categories by revenue
- **#1 health_beauty: R$ 1,233,131.72** (8,647 orders), followed by watches_gifts R$ 1,166,176.98 and bed_bath_table R$ 1,023,434.76.
- The top 3 categories are all everyday/home goods, not electronics — computers_accessories is only 5th (R$ 888,724.61).

## Q3 — Top 10 states by revenue
- **São Paulo (SP) dominates: R$ 5,770,266.19 — 37.4% of all revenue**, 40,500 orders, but the lowest AOV in the top 10 (R$ 142.48).
- **Highest AOV: Bahia (BA) at R$ 181.59**; Rio de Janeiro is #2 by revenue (R$ 2,055,690.45).

## Q4 — Payment method mix
- **Credit card: 77.02% of orders and 78.46% of revenue, average 3.5 installments.**
- Boleto (bank slip): 19.89% of orders, 17.96% of revenue, always 1 installment.
- Voucher 3.81% / debit card only 1.54% of orders — debit is barely used.

## Q5 — Delivery performance
- **Overall: 12.6 days average delivery, 8.1% of orders late** (delivered after the estimated date).
- **Worst: Maranhão (MA) — 21.6 days average, 19.7% late.** Ceará (CE) 21.3 days / 15.3% late; Bahia (BA) 19.3 days / 14.0% late.
- **Best: Paraná (PR) — 12.0 days, only 5.0% late.** São Paulo is fast (8.8 days, 5.9% late) because sellers and customers are concentrated there.

## Q6 — Review scores
- **Overall average review score: 4.09 out of 5** (99,224 reviews). 5 stars: 57.8%; 1 star: 11.5%.
- **Worst category: office_furniture — 3.49 average, 21.0% one-star reviews** (1,687 reviews). Next worst: fashion_male_clothing 3.64 (26.0% one-star, only 131 reviews) and fixed_telephony 3.68.

## Q7 — Repeat customers
- **Only 2,801 customers (3.0%) ordered more than once — but they bring 5.6% of revenue (R$ 864,357.21).**
- 90,556 one-time customers (97.0%) account for 94.4% of revenue. Olist is overwhelmingly a first-purchase business; retention is the growth lever.

## Q8 — Monthly running total of revenue
- **Cumulative revenue crossed R$ 1M in April 2017 (R$ 1,250,752.22) and R$ 10M in March 2018 (R$ 10,135,282.31)**, ending at R$ 15,422,461.77 in August 2018.

## Q9 — Top 3 products in each top-5 category
- **Single highest-revenue product: a health_beauty product (id `bb50f2…`) — R$ 63,560.00 from 186 orders.**
- In computers_accessories the top product made R$ 45,620.56; in sports_leisure the top product made only R$ 9,070.00 — that category's revenue is spread thinly across many products.

## Q10 — Seller concentration
- **Top seller: R$ 226,987.93 — just 1.72% of product revenue. The top 10 sellers together take only 13.27%.**
- **The other ~3,085 sellers share the remaining 86.73% (R$ 11,466,698.11).** Revenue is not concentrated — Olist is a true long-tail marketplace.
