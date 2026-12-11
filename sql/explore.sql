-- Data exploration on the staging copy. Read-only.
-- Run with psql (the \qecho lines are psql labels): see the command in the guide.

\qecho '=== 1. SIZE AND FRESHNESS ==='
select 'categories' as tbl, count(*) as n, min(updated_at) as oldest, max(updated_at) as newest from staging.categories
union all select 'customers', count(*), min(updated_at), max(updated_at) from staging.customers
union all select 'addresses', count(*), min(updated_at), max(updated_at) from staging.addresses
union all select 'products', count(*), min(updated_at), max(updated_at) from staging.products
union all select 'orders', count(*), min(updated_at), max(updated_at) from staging.orders
union all select 'order_items', count(*), min(updated_at), max(updated_at) from staging.order_items
union all select 'payments', count(*), min(updated_at), max(updated_at) from staging.payments
order by tbl;

\qecho '=== 2. NULLS ==='
select count(*) as customers,
  count(*) filter (where email is null) as null_email,
  count(*) filter (where phone is null) as null_phone,
  count(*) filter (where first_name is null or last_name is null) as null_name,
  count(*) filter (where signup_date is null) as null_signup
from staging.customers;

select count(*) as products,
  count(*) filter (where sku is null) as null_sku,
  count(*) filter (where product_name is null) as null_name,
  count(*) filter (where unit_price is null) as null_price,
  count(*) filter (where cost_price is null) as null_cost,
  count(*) filter (where category_id is null) as null_category
from staging.products;

select count(*) as orders,
  count(*) filter (where customer_id is null) as null_customer,
  count(*) filter (where order_date is null) as null_date,
  count(*) filter (where status is null) as null_status,
  count(*) filter (where total_amount is null) as null_total
from staging.orders;

select count(*) as order_items,
  count(*) filter (where order_id is null) as null_order,
  count(*) filter (where product_id is null) as null_product,
  count(*) filter (where quantity is null) as null_qty,
  count(*) filter (where unit_price is null) as null_price,
  count(*) filter (where discount_pct is null) as null_discount
from staging.order_items;

select count(*) as payments,
  count(*) filter (where order_id is null) as null_order,
  count(*) filter (where payment_method is null) as null_method,
  count(*) filter (where payment_status is null) as null_status,
  count(*) filter (where amount is null) as null_amount
from staging.payments;

\qecho '=== 3. DUPLICATES ==='
\qecho 'customers sharing an email (ignoring case and spaces)'
select lower(trim(email)) as email_norm, count(*) as n
from staging.customers where email is not null
group by 1 having count(*) > 1 order by n desc limit 20;

\qecho 'products sharing a sku'
select upper(trim(sku)) as sku_norm, count(*) as n
from staging.products where sku is not null
group by 1 having count(*) > 1 order by n desc limit 20;

\qecho 'payments sharing a transaction_ref'
select transaction_ref, count(*) as n
from staging.payments where transaction_ref is not null
group by 1 having count(*) > 1 order by n desc limit 20;

\qecho '=== 4. INCONSISTENT TEXT ==='
\qecho 'orders.status'
select status, count(*) as n from staging.orders group by 1 order by 2 desc;
\qecho 'payments.payment_method'
select payment_method, count(*) as n from staging.payments group by 1 order by 2 desc;
\qecho 'payments.payment_status'
select payment_status, count(*) as n from staging.payments group by 1 order by 2 desc;
\qecho 'addresses.country'
select country, count(*) as n from staging.addresses group by 1 order by 2 desc;
\qecho 'addresses.address_type'
select address_type, count(*) as n from staging.addresses group by 1 order by 2 desc;

\qecho 'distinct values as typed vs after lower+trim (a gap means messy spelling)'
select 'orders.status' as col, count(distinct status) as as_typed, count(distinct lower(trim(status))) as normalised from staging.orders
union all select 'payments.payment_method', count(distinct payment_method), count(distinct lower(trim(payment_method))) from staging.payments
union all select 'payments.payment_status', count(distinct payment_status), count(distinct lower(trim(payment_status))) from staging.payments
union all select 'addresses.country', count(distinct country), count(distinct lower(trim(country))) from staging.addresses
union all select 'addresses.state', count(distinct state), count(distinct lower(trim(state))) from staging.addresses
union all select 'addresses.city', count(distinct city), count(distinct lower(trim(city))) from staging.addresses;

\qecho 'stray spaces and casing'
select count(*) filter (where first_name <> trim(first_name) or last_name <> trim(last_name)) as names_with_spaces,
       count(*) filter (where email <> lower(email)) as emails_not_lowercase,
       count(*) filter (where email <> trim(email)) as emails_with_spaces
from staging.customers;
select count(*) filter (where product_name <> trim(product_name)) as product_names_with_spaces,
       count(*) filter (where sku <> upper(sku)) as skus_not_uppercase
from staging.products;

\qecho '=== 5. INVALID NUMBERS ==='
\qecho 'products'
select min(unit_price) as min_price, max(unit_price) as max_price,
  count(*) filter (where unit_price <= 0) as nonpositive_price,
  count(*) filter (where cost_price < 0) as negative_cost,
  count(*) filter (where cost_price > unit_price) as cost_above_price
from staging.products;

\qecho 'order_items (check the discount range: about 0-1 means a fraction, about 0-100 means percent)'
select min(quantity) as min_qty, max(quantity) as max_qty,
  count(*) filter (where quantity <= 0) as nonpositive_qty,
  min(unit_price) as min_price,
  count(*) filter (where unit_price <= 0) as nonpositive_price,
  min(discount_pct) as min_discount, max(discount_pct) as max_discount,
  count(*) filter (where discount_pct < 0 or discount_pct > 100) as discount_out_of_range
from staging.order_items;

\qecho 'payments'
select min(amount) as min_amount, max(amount) as max_amount,
  count(*) filter (where amount <= 0) as nonpositive_amount
from staging.payments;

\qecho 'orders'
select min(total_amount) as min_total, max(total_amount) as max_total,
  count(*) filter (where total_amount <= 0) as nonpositive_total
from staging.orders;

\qecho '=== 6. ORPHANS (broken relationships) ==='
select 'orders with no matching customer' as problem, count(*) as n
from staging.orders o
left join staging.customers c on c.customer_id = o.customer_id
where c.customer_id is null
union all
select 'orders with unknown shipping address', count(*)
from staging.orders o
left join staging.addresses a on a.address_id = o.shipping_address_id
where o.shipping_address_id is not null and a.address_id is null
union all
select 'order_items with no matching order', count(*)
from staging.order_items oi
left join staging.orders o on o.order_id = oi.order_id
where o.order_id is null
union all
select 'order_items with no matching product', count(*)
from staging.order_items oi
left join staging.products p on p.product_id = oi.product_id
where p.product_id is null
union all
select 'payments with no matching order', count(*)
from staging.payments p
left join staging.orders o on o.order_id = p.order_id
where o.order_id is null
union all
select 'addresses with no matching customer', count(*)
from staging.addresses a
left join staging.customers c on c.customer_id = a.customer_id
where c.customer_id is null
union all
select 'products with unknown category', count(*)
from staging.products p
left join staging.categories c on c.category_id = p.category_id
where p.category_id is not null and c.category_id is null
union all
select 'orders with no line items', count(*)
from staging.orders o
where not exists (select 1 from staging.order_items oi where oi.order_id = o.order_id)
union all
select 'orders with no payment', count(*)
from staging.orders o
where not exists (select 1 from staging.payments p where p.order_id = o.order_id);

\qecho '=== 7. DOES THE ORDER TOTAL MATCH ITS LINE ITEMS? ==='
\qecho '(if discount_pct is a fraction, not a percent, remove the /100.0 below)'
with items as (
  select order_id,
         round(sum(quantity * unit_price * (1 - discount_pct / 100.0)), 2) as calc_total
  from staging.order_items group by order_id
)
select count(*) as orders_compared,
       count(*) filter (where abs(o.total_amount - i.calc_total) > 0.01) as mismatched
from staging.orders o
join items i on i.order_id = o.order_id;

\qecho '=== 8. PAYMENTS ==='
\qecho 'payments per order'
select payments_per_order, count(*) as orders
from (
  select o.order_id, count(p.payment_id) as payments_per_order
  from staging.orders o
  left join staging.payments p on p.order_id = o.order_id
  group by o.order_id
) t
group by 1 order by 1;

\qecho 'payments by status'
select payment_status, count(*) as n, sum(amount) as total_amount
from staging.payments group by 1 order by 2 desc;

\qecho '=== 9. DATES ==='
select count(*) filter (where order_date > now()) as future_orders,
       min(order_date) as first_order, max(order_date) as last_order
from staging.orders;

select count(*) filter (where signup_date > current_date) as future_signups,
       min(signup_date) as first_signup, max(signup_date) as last_signup
from staging.customers;

select count(*) as orders_before_signup
from staging.orders o
join staging.customers c on c.customer_id = o.customer_id
where o.order_date::date < c.signup_date;

select count(*) as paid_before_order
from staging.payments p
join staging.orders o on o.order_id = p.order_id
where p.paid_at < o.order_date;

\qecho '=== 10. CUSTOMER ADDRESSES (decides how dim_customer picks a location) ==='
select count(*) filter (where defaults = 0) as customers_no_default,
       count(*) filter (where defaults = 1) as customers_one_default,
       count(*) filter (where defaults > 1) as customers_many_defaults
from (
  select c.customer_id, count(a.address_id) filter (where a.is_default) as defaults
  from staging.customers c
  left join staging.addresses a on a.customer_id = c.customer_id
  group by c.customer_id
) t;