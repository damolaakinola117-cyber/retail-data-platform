-- Warehouse setup for retail_dw.
-- Create the database first:  CREATE DATABASE retail_dw;
-- Safe to re-run: everything uses "if not exists".

create schema if not exists staging;
create schema if not exists analytics;

-- ---------------------------------------------------------------
-- STAGING: raw copies of the source tables (schema: shop).
-- No cleaning and no foreign keys here: the source data is messy,
-- and staging must accept it as-is. dbt cleans it later.
-- _loaded_at records when each row last landed in the warehouse.
-- ---------------------------------------------------------------

create table if not exists staging.categories (
    category_id    integer primary key,
    category_name  text,
    description    text,
    created_at     timestamptz,
    updated_at     timestamptz,
    _loaded_at     timestamptz not null default now()
);

create table if not exists staging.customers (
    customer_id    bigint primary key,
    first_name     text,
    last_name      text,
    email          text,
    phone          text,
    signup_date    date,
    is_active      boolean,
    created_at     timestamptz,
    updated_at     timestamptz,
    _loaded_at     timestamptz not null default now()
);

create table if not exists staging.addresses (
    address_id     bigint primary key,
    customer_id    bigint,
    address_type   text,
    address_line   text,
    city           text,
    state          text,
    country        text,
    postal_code    text,
    is_default     boolean,
    created_at     timestamptz,
    updated_at     timestamptz,
    _loaded_at     timestamptz not null default now()
);

create table if not exists staging.products (
    product_id     bigint primary key,
    category_id    integer,
    sku            text,
    product_name   text,
    unit_price     numeric,
    cost_price     numeric,
    is_active      boolean,
    created_at     timestamptz,
    updated_at     timestamptz,
    _loaded_at     timestamptz not null default now()
);

create table if not exists staging.orders (
    order_id             bigint primary key,
    customer_id          bigint,
    shipping_address_id  bigint,
    order_date           timestamptz,
    status               text,
    total_amount         numeric,
    created_at           timestamptz,
    updated_at           timestamptz,
    _loaded_at           timestamptz not null default now()
);

create table if not exists staging.order_items (
    order_item_id  bigint primary key,
    order_id       bigint,
    product_id     bigint,
    quantity       integer,
    unit_price     numeric,
    discount_pct   numeric,
    created_at     timestamptz,
    updated_at     timestamptz,
    _loaded_at     timestamptz not null default now()
);

create table if not exists staging.payments (
    payment_id       bigint primary key,
    order_id         bigint,
    payment_method   text,
    payment_status   text,
    amount           numeric,
    transaction_ref  text,
    paid_at          timestamptz,
    created_at       timestamptz,
    updated_at       timestamptz,
    _loaded_at       timestamptz not null default now()
);

-- ---------------------------------------------------------------
-- Watermark: the last updated_at successfully loaded per table.
-- The incremental load reads this, then advances it only after a
-- successful load.
-- ---------------------------------------------------------------

create table if not exists staging.etl_watermark (
    table_name       text primary key,
    last_updated_at  timestamptz,
    last_run_at      timestamptz
);