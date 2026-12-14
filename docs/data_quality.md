# Data Quality Report

Explored on the staging copy of the `shop` schema (read-only queries in `sql/explore.sql` and `sql/explore_followup.sql`).

Row counts: categories 8, products 48, customers 310, addresses 465, orders 1,500, order_items 3,651, payments 1,583.

## Problems found

| # | Table | Problem | Rows affected | How dbt handles it |
|---|-------|---------|---------------|--------------------|
| 1 | customers | Customers 301-310 are repeat entries of customers 32-42: same email, phone and last name, first name in capitals, signup 3 days later | 10 duplicate records | Deduplicate on `lower(trim(email))`, keep the earliest `customer_id`, and map each duplicate id to it so its orders still attach |
| 2 | customers | Emails contain uppercase letters | 18 | `lower(trim(email))` in the staging model |
| 3 | customers | Missing email and phone | 15 email, 12 phone | Keep the rows; leave NULL (no analysis question needs them) |
| 4 | products | Missing `cost_price` | 5 of 48 | Keep; profit is NULL for these products and `has_cost = false` |
| 5 | orders | Status spelled inconsistently: `Completed` and `COMPLETE` next to `completed` | 137 (69 + 68) | `lower(trim())`, then map `complete` to `completed` |
| 6 | orders | Zero or negative `total_amount` (lowest is -5,500) | 16 | `is_valid_order = false`; exclude from facts |
| 7 | orders | Orders with no line items | 15 | Same orders as row 6; excluded from `fact_order_items` |
| 8 | orders | Orders with no payment | 16 | Same orders as row 6; `has_payment = false` |
| 9 | orders | Header total differs from the sum of its line items | 7 of 1,485 compared | Compute `line_revenue` from quantity x price x (1 - discount/100); do not trust the header total |
| 10 | orders / order_items | Six orders are dated 13 Dec 2026, after their own `updated_at` (23 Nov), and five are marked `completed`; 15 order items also carry a future `updated_at` | 6 orders, 15 items | `is_future_dated` flag (order date after its last update); exclude from revenue analysis; the pipeline caps its watermark at the current time |
| 11 | order_items | Quantity of zero or below (minimum -1) | 5 | `is_valid_quantity = false`; exclude from revenue |
| 12 | payments | The placeholder `TXN-DUPLICATE-REF` is reused on 7 different payments (different orders and amounts) | 7 | Set `transaction_ref` to NULL for the placeholder; keep all 7 payments; never use it as a key |
| 13 | payments | Payment dated before its order | 9 | Keep; `paid_before_order` flag |

Rows 6-8 overlap. The same 15 orders have no items, no payment and a non-positive total, and a 16th has a non-positive total and no payment. They look like empty or placeholder orders, and they are excluded from the facts as one group.

## Checks that came back clean

- No duplicate SKUs; no whitespace problems in names, emails or SKUs
- No orphan rows: orders to customers and addresses, order_items to orders and products, payments to orders, addresses to customers, products to categories
- No zero or negative product prices, cost above price, or non-positive payment amounts
- Discounts are percentages from 0 to 15, all in range
- Every customer has exactly one default address (310 of 310), so `dim_customer` takes location from the default address
- `country` has one value; payment methods and statuses are consistent
- No future signups, and no orders placed before the customer signed up
- 99 orders have two payment attempts; they stay as separate rows,
 which matches the one-row-per-attempt grain of `fact_payments`
 