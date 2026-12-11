-- DEV ONLY: fake "shop" source for testing the pipeline while the real
-- source credentials are pending. Run it in its own database: retail_source_mock.
-- Safe to re-run: it drops and rebuilds the shop schema.

select setseed(0.42);
drop schema if exists shop cascade;
create schema shop;

create table shop.categories (
    category_id integer primary key, category_name text unique, description text,
    created_at timestamptz, updated_at timestamptz);
create table shop.customers (
    customer_id bigint primary key, first_name text, last_name text, email text,
    phone text, signup_date date, is_active boolean,
    created_at timestamptz, updated_at timestamptz);
create table shop.addresses (
    address_id bigint primary key, customer_id bigint, address_type text,
    address_line text, city text, state text, country text, postal_code text,
    is_default boolean, created_at timestamptz, updated_at timestamptz);
create table shop.products (
    product_id bigint primary key, category_id integer, sku text unique,
    product_name text, unit_price numeric, cost_price numeric, is_active boolean,
    created_at timestamptz, updated_at timestamptz);
create table shop.orders (
    order_id bigint primary key, customer_id bigint, shipping_address_id bigint,
    order_date timestamptz, status text, total_amount numeric,
    created_at timestamptz, updated_at timestamptz);
create table shop.order_items (
    order_item_id bigint primary key, order_id bigint, product_id bigint,
    quantity integer, unit_price numeric, discount_pct numeric,
    created_at timestamptz, updated_at timestamptz);
create table shop.payments (
    payment_id bigint primary key, order_id bigint, payment_method text,
    payment_status text, amount numeric, transaction_ref text, paid_at timestamptz,
    created_at timestamptz, updated_at timestamptz);

insert into shop.categories values
 (1,'Electronics','Gadgets',now(),now()), (2,'Clothing','Apparel',now(),now()),
 (3,'Home','Home goods',now(),now()), (4,'Books','Printed books',now(),now()),
 (5,'Sports','Sports gear',now(),now());

insert into shop.customers
select i,
  (array['Ada','Tunde','Chioma','Emeka','Fatima','Seyi','Ngozi','Bola'])[1 + (i % 8)],
  (array['Obi','Bello','Okafor','Adeyemi','Musa','Eze'])[1 + (i % 6)],
  'user' || i || '@example.com',
  '0803' || lpad(i::text, 7, '0'),
  current_date - (random() * 300)::int,
  random() > 0.1,
  now() - interval '200 days' + (i || ' minutes')::interval,
  now() - interval '200 days' + (i || ' minutes')::interval
from generate_series(1, 200) i;

insert into shop.addresses
select i, ((i - 1) % 200) + 1,
  case when i <= 200 then 'shipping' else 'billing' end,
  i || ' Main Street',
  (array['Lagos','Abuja','Ibadan','Port Harcourt','Kano'])[1 + (i % 5)],
  (array['Lagos','FCT','Oyo','Rivers','Kano'])[1 + (i % 5)],
  (array['Nigeria','Nigeria','nigeria','NG','Nigeria '])[1 + (i % 5)],
  lpad((100000 + i)::text, 6, '0'),
  i <= 200,
  now() - interval '200 days', now() - interval '200 days'
from generate_series(1, 300) i;

insert into shop.products
select i, 1 + (i % 5), 'SKU-' || lpad(i::text, 4, '0'), 'Product ' || i,
  price, round(price * 0.6, 2), true,
  now() - interval '200 days', now() - interval '200 days'
from (select i, round((500 + random() * 49500)::numeric, 2) as price
      from generate_series(1, 30) i) t;

insert into shop.orders
select i, 1 + (i % 200), 1 + (i % 200), d,
  (array['pending','shipped','delivered','delivered','delivered','cancelled'])[1 + (i % 6)],
  0, d, d
from (select i, now() - ((random() * 120)::int || ' days')::interval as d
      from generate_series(1, 1000) i) t;

insert into shop.order_items
select i, o.order_id, p.product_id, 1 + (i % 4), p.unit_price,
  (array[0, 0, 5, 10, 15])[1 + (i % 5)], o.order_date, o.order_date
from generate_series(1, 3000) i
join shop.orders o on o.order_id = 1 + (i % 1000)
join shop.products p on p.product_id = 1 + (i % 30);

update shop.orders o set total_amount = coalesce((
  select round(sum(quantity * unit_price * (1 - discount_pct / 100.0)), 2)
  from shop.order_items oi where oi.order_id = o.order_id), 0);

insert into shop.payments
select i, o.order_id,
  (array['card','bank_transfer','ussd','card','wallet'])[1 + (i % 5)],
  (array['success','success','success','failed','pending'])[1 + (i % 5)],
  o.total_amount, 'TX' || lpad(i::text, 8, '0'),
  o.order_date + interval '5 minutes', o.order_date, o.order_date
from generate_series(1, 1300) i
join shop.orders o on o.order_id = 1 + ((i - 1) % 1000);

-- Inject mess, like the guide warns about
update shop.customers set email = null where customer_id % 37 = 0;
update shop.customers set email = upper(email) where customer_id % 29 = 0;
update shop.customers set phone = null where customer_id % 23 = 0;
insert into shop.customers values
 (201,'Ada','Obi','USER9@EXAMPLE.COM','08030000009', current_date - 10, true,
  now() - interval '10 days', now() - interval '10 days');
update shop.products set unit_price = -1 where product_id = 7;
update shop.products set product_name = upper(product_name) where product_id % 11 = 0;
update shop.orders set status = upper(status) where order_id % 41 = 0;
update shop.orders set status = 'Delivered ' where order_id % 53 = 0;
update shop.order_items set quantity = 0 where order_item_id % 500 = 0;
update shop.order_items set discount_pct = 150 where order_item_id = 123;
update shop.payments set payment_method = upper(payment_method) where payment_id % 31 = 0;