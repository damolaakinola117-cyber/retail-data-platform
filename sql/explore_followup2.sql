\qecho '=== E. Do the duplicate customers (301-310) have orders? ==='
select c.customer_id, c.first_name, count(o.order_id) as orders
from staging.customers c
left join staging.orders o on o.customer_id = c.customer_id
where c.customer_id between 301 and 310
group by 1, 2 order by 1;

\qecho '=== F. Orders dated after their own last update ==='
select count(*) as order_date_after_updated_at
from staging.orders where order_date > updated_at;