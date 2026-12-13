#!/usr/bin/env bash
# ============================================================================
# Load the Olist CSVs into PostgreSQL.
#
# Usage (from the project root):
#   bash postgres/load_pg.sh
#
# What it does:
#   1. Creates the `olist` database if it does not exist.
#   2. Creates the tables from postgres/schema_pg.sql (real PG types).
#   3. Bulk-loads the 8 CSVs with \copy (CSV HEADER, empty fields -> NULL).
#   4. Adds foreign keys, then ANALYZE.
#
# Requires: PostgreSQL server running locally, psql on PATH, and a postgres
# superuser you can connect as (this script uses local trust auth or the
# current OS user; edit PSQL if your setup differs).
# ============================================================================
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PSQL="${PSQL:-psql -U postgres -v ON_ERROR_STOP=1}"
DB="olist"

echo "== Creating database $DB (if missing) =="
$PSQL -d postgres -tc "SELECT 1 FROM pg_database WHERE datname = '$DB'" \
  | grep -q 1 || $PSQL -d postgres -c "CREATE DATABASE $DB;"

echo "== Creating tables =="
$PSQL -d "$DB" -f "$PROJECT_DIR/postgres/schema_pg.sql"

echo "== Loading CSVs (this takes a minute) =="
$PSQL -d "$DB" <<SQL
\\copy orders FROM '$PROJECT_DIR/data/olist_orders_dataset.csv' WITH (FORMAT csv, HEADER true)
\\copy order_items FROM '$PROJECT_DIR/data/olist_order_items_dataset.csv' WITH (FORMAT csv, HEADER true)
\\copy payments FROM '$PROJECT_DIR/data/olist_order_payments_dataset.csv' WITH (FORMAT csv, HEADER true)
\\copy customers FROM '$PROJECT_DIR/data/olist_customers_dataset.csv' WITH (FORMAT csv, HEADER true)
\\copy products FROM '$PROJECT_DIR/data/olist_products_dataset.csv' WITH (FORMAT csv, HEADER true)
\\copy reviews FROM '$PROJECT_DIR/data/olist_order_reviews_dataset.csv' WITH (FORMAT csv, HEADER true)
\\copy sellers FROM '$PROJECT_DIR/data/olist_sellers_dataset.csv' WITH (FORMAT csv, HEADER true)
\\copy category_translation FROM '$PROJECT_DIR/data/product_category_name_translation.csv' WITH (FORMAT csv, HEADER true)
SQL

echo "== Adding foreign keys =="
$PSQL -d "$DB" <<SQL
ALTER TABLE order_items ADD CONSTRAINT fk_items_order
    FOREIGN KEY (order_id) REFERENCES orders (order_id);
ALTER TABLE order_items ADD CONSTRAINT fk_items_product
    FOREIGN KEY (product_id) REFERENCES products (product_id);
ALTER TABLE order_items ADD CONSTRAINT fk_items_seller
    FOREIGN KEY (seller_id) REFERENCES sellers (seller_id);
ALTER TABLE payments ADD CONSTRAINT fk_payments_order
    FOREIGN KEY (order_id) REFERENCES orders (order_id);
ALTER TABLE reviews ADD CONSTRAINT fk_reviews_order
    FOREIGN KEY (order_id) REFERENCES orders (order_id);
ALTER TABLE orders ADD CONSTRAINT fk_orders_customer
    FOREIGN KEY (customer_id) REFERENCES customers (customer_id);
ANALYZE;
SQL

echo "== Row counts =="
$PSQL -d "$DB" -c "
SELECT 'orders', COUNT(*) FROM orders UNION ALL
SELECT 'order_items', COUNT(*) FROM order_items UNION ALL
SELECT 'payments', COUNT(*) FROM payments UNION ALL
SELECT 'customers', COUNT(*) FROM customers UNION ALL
SELECT 'products', COUNT(*) FROM products UNION ALL
SELECT 'reviews', COUNT(*) FROM reviews UNION ALL
SELECT 'sellers', COUNT(*) FROM sellers UNION ALL
SELECT 'category_translation', COUNT(*) FROM category_translation
ORDER BY 1;"
echo "Done. Database '$DB' is ready."
