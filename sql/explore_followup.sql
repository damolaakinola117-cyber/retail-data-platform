\qecho '=== A. Duplicate emails: same person or not? ==='
select lower(trim(email)) as email_norm, customer_id, first_name, last_name, phone, signup_date
from staging.customers
where lower(trim(email)) in (
  select lower(trim(email)) from staging.customers
  where email is not null group by 1 having count(*) > 1)
order by 1, customer_id;

\qecho '=== B. The reused transaction_ref ==='
select payment_id, order_id, payment_status, amount, paid_at
from staging.payments where transaction_ref = 'TXN-DUPLICATE-REF' order by payment_id;

\qecho '=== C. Do the order problems overlap? ==='
select
  count(*) filter (where total_amount <= 0) as nonpositive_total,
  count(*) filter (where total_amount <= 0
    and not exists (select 1 from staging.order_items i where i.order_id = o.order_id)) as nonpositive_and_no_items,
  count(*) filter (where total_amount <= 0
    and not exists (select 1 from staging.payments p where p.order_id = o.order_id)) as nonpositive_and_no_payment,
  count(*) filter (where not exists (select 1 from staging.order_items i where i.order_id = o.order_id)
    and not exists (select 1 from staging.payments p where p.order_id = o.order_id)) as no_items_and_no_payment
from staging.orders o;

\qecho '=== D. Future dates ==='
select order_id, order_date, status, total_amount, updated_at
from staging.orders where order_date > now() order by order_date;
select count(*) as items_updated_in_future, max(updated_at) as newest
from staging.order_items where updated_at > now();