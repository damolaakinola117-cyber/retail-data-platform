```mermaid
erDiagram
    DIM_CUSTOMER ||--o{ FACT_ORDER_ITEMS : "customer_key"
    DIM_PRODUCT ||--o{ FACT_ORDER_ITEMS : "product_key"
    DIM_DATE ||--o{ FACT_ORDER_ITEMS : "order_date_key"
    DIM_CUSTOMER ||--o{ FACT_PAYMENTS : "customer_key"
    DIM_DATE ||--o{ FACT_PAYMENTS : "payment_date_key"

    FACT_ORDER_ITEMS {
        bigint order_item_id PK
        bigint order_id
        text customer_key FK
        text product_key FK
        int order_date_key FK
        text order_status
        boolean is_suspect_date
        int quantity
        numeric unit_price
        numeric discount_pct
        numeric line_revenue
        numeric line_cost
        numeric line_profit
        timestamptz source_updated_at
    }

    FACT_PAYMENTS {
        bigint payment_id PK
        bigint order_id
        text customer_key FK
        int payment_date_key FK
        text payment_method
        text payment_status
        boolean is_successful
        numeric amount
        text transaction_ref
        boolean paid_at_missing
        boolean paid_before_order
    }

    DIM_CUSTOMER {
        text customer_key PK
        bigint customer_id
        text full_name
        text email
        text phone
        date signup_date
        boolean is_active
        text city
        text state
        text country
        text region
    }

    DIM_PRODUCT {
        text product_key PK
        bigint product_id
        text sku
        text product_name
        text category_name
        numeric unit_price
        numeric cost_price
        boolean has_cost
        boolean is_active
    }

    DIM_DATE {
        int date_key PK
        date full_date
        int year
        int quarter
        int month
        text month_name
        text year_month
        int day_of_week
        text day_name
        boolean is_weekend
    }
```
region in dim_customer comes from the state_region seed