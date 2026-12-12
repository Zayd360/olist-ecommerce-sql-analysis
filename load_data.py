#!/usr/bin/env python3
"""Load Olist CSVs into SQLite ecommerce.db. Prints row count per table."""
import sqlite3, pandas as pd
from pathlib import Path

BASE = Path(__file__).resolve().parent
DATA = BASE / "data"
DB = BASE / "ecommerce.db"

TABLES = {
    "orders": "olist_orders_dataset.csv",
    "order_items": "olist_order_items_dataset.csv",
    "payments": "olist_order_payments_dataset.csv",
    "customers": "olist_customers_dataset.csv",
    "products": "olist_products_dataset.csv",
    "reviews": "olist_order_reviews_dataset.csv",
    "sellers": "olist_sellers_dataset.csv",
    "category_translation": "product_category_name_translation.csv",
}

if DB.exists():
    DB.unlink()
con = sqlite3.connect(DB)
for table, fname in TABLES.items():
    df = pd.read_csv(DATA / fname, low_memory=False)
    df.to_sql(table, con, index=False)
    print(f"{table}: {len(df):,} rows, {len(df.columns)} cols")

con.execute("VACUUM")
con.commit()
print("DB size:", DB.stat().st_size, "bytes")
con.close()
