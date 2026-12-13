-- ============================================================================
-- Olist Brazilian E-Commerce — PostgreSQL schema
-- Same 8 tables as schema.sql, but with real PostgreSQL types instead of
-- SQLite's loose typing: TIMESTAMP for dates, NUMERIC(10,2) for money,
-- INTEGER for counts, and primary keys. Foreign keys are added by
-- load_pg.sh AFTER the data is loaded.
--
-- Database: olist   Run:  psql -U postgres -d olist -f schema_pg.sql
-- ============================================================================

CREATE TABLE IF NOT EXISTS orders (
    order_id                     TEXT PRIMARY KEY,
    customer_id                  TEXT NOT NULL,
    order_status                 TEXT NOT NULL,
    order_purchase_timestamp     TIMESTAMP,
    order_approved_at            TIMESTAMP,
    order_delivered_carrier_date TIMESTAMP,
    order_delivered_customer_date TIMESTAMP,
    order_estimated_delivery_date TIMESTAMP
);

CREATE TABLE IF NOT EXISTS order_items (
    order_id          TEXT NOT NULL,
    order_item_id     INTEGER NOT NULL,
    product_id        TEXT NOT NULL,
    seller_id         TEXT NOT NULL,
    shipping_limit_date TIMESTAMP,
    price             NUMERIC(10, 2),
    freight_value     NUMERIC(10, 2),
    PRIMARY KEY (order_id, order_item_id)
);

CREATE TABLE IF NOT EXISTS payments (
    order_id            TEXT NOT NULL,
    payment_sequential  INTEGER NOT NULL,
    payment_type        TEXT NOT NULL,
    payment_installments INTEGER,
    payment_value       NUMERIC(10, 2),
    PRIMARY KEY (order_id, payment_sequential)
);

CREATE TABLE IF NOT EXISTS customers (
    customer_id            TEXT PRIMARY KEY,
    customer_unique_id     TEXT NOT NULL,
    customer_zip_code_prefix INTEGER,
    customer_city          TEXT,
    customer_state         TEXT
);

CREATE TABLE IF NOT EXISTS products (
    product_id               TEXT PRIMARY KEY,
    product_category_name    TEXT,
    product_name_lenght      INTEGER,
    product_description_lenght INTEGER,
    product_photos_qty       INTEGER,
    product_weight_g         INTEGER,
    product_length_cm        NUMERIC(6, 1),
    product_height_cm        NUMERIC(6, 1),
    product_width_cm         NUMERIC(6, 1)
);

CREATE TABLE IF NOT EXISTS reviews (
    -- NOTE: review_id is NOT a primary key. The source data reuses review_ids:
    -- 789 ids appear more than once (e.g. 3242cc306a9218d0377831e175d62fbf
    -- belongs to two different orders). SQLite loaded all 99,224 rows, so
    -- PostgreSQL must too, or the review counts would not match.
    review_id               TEXT,
    order_id                TEXT NOT NULL,
    review_score            INTEGER,
    review_comment_title    TEXT,
    review_comment_message  TEXT,
    review_creation_date    TIMESTAMP,
    review_answer_timestamp TIMESTAMP
);

CREATE TABLE IF NOT EXISTS sellers (
    seller_id              TEXT PRIMARY KEY,
    seller_zip_code_prefix INTEGER,
    seller_city            TEXT,
    seller_state           TEXT
);

CREATE TABLE IF NOT EXISTS category_translation (
    product_category_name         TEXT PRIMARY KEY,
    product_category_name_english TEXT NOT NULL
);

-- Indexes for the joins the analysis runs most often
CREATE INDEX IF NOT EXISTS idx_orders_customer_id ON orders (customer_id);
CREATE INDEX IF NOT EXISTS idx_orders_status ON orders (order_status);
CREATE INDEX IF NOT EXISTS idx_orders_purchase_ts ON orders (order_purchase_timestamp);
CREATE INDEX IF NOT EXISTS idx_items_product_id ON order_items (product_id);
CREATE INDEX IF NOT EXISTS idx_items_seller_id ON order_items (seller_id);
CREATE INDEX IF NOT EXISTS idx_payments_order_id ON payments (order_id);
CREATE INDEX IF NOT EXISTS idx_reviews_order_id ON reviews (order_id);
CREATE INDEX IF NOT EXISTS idx_customers_unique_id ON customers (customer_unique_id);
