# Warehouse design

## Grain

- `fact_order_items`: one row per order line item (one product on one order).
- `fact_payments`: one row per payment attempt for an order.

## Design decision

I created `fact_payments` as its own fact table instead of adding payment columns to `fact_order_items`. An order can have several payment attempts and several line items, so joining them in one table would repeat payment amounts and inflate revenue totals. Keeping payments at their own grain (one row per payment attempt) makes the payment success rate by method query accurate.

## Warehouse ERD

```mermaid
erDiagram
    DIM_CUSTOMER ||--o{ FACT_ORDER_ITEMS : "customer_key"
    DIM_PRODUCT ||--o{ FACT_ORDER_ITEMS : "product_key"
    DIM_DATE ||--o{ FACT_ORDER_ITEMS : "order_date_key"
    DIM_DATE ||--o{ FACT_PAYMENTS : "payment_date_key"
    DIM_CUSTOMER ||--o{ FACT_PAYMENTS : "customer_key"

    FACT_ORDER_ITEMS {
        bigint order_item_id PK
        bigint order_id
        string customer_key FK
        string product_key FK
        int order_date_key FK
        string order_status
        int quantity
        numeric unit_price
        numeric discount_pct
        numeric line_revenue
        numeric line_cost
    }

    FACT_PAYMENTS {
        bigint payment_id PK
        bigint order_id
        string customer_key FK
        int payment_date_key FK
        string payment_method
        string payment_status
        numeric amount
    }

    DIM_CUSTOMER {
        string customer_key PK
        bigint customer_id
        string full_name
        string email
        string city
        string state
        string country
        date signup_date
        boolean is_active
    }

    DIM_PRODUCT {
        string product_key PK
        bigint product_id
        string sku
        string product_name
        string category_name
        numeric unit_price
        numeric cost_price
        boolean is_active
    }

    DIM_DATE {
        int date_key PK
        date full_date
        int year
        int quarter
        int month
        string month_name
        int day_of_week
        boolean is_weekend
    }
```