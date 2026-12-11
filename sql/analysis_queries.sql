-- Analysis queries on the analytics star schema.
--
-- Revenue definition used throughout:
--   revenue = fact_order_items.line_revenue = quantity x unit_price x (1 - discount_pct / 100)
--   counted only for orders that are NOT cancelled or refunded
--   and NOT flagged is_suspect_date (order dated after its own last update).
-- Invalid rows (quantity <= 0, non-positive order totals) are already
-- excluded from the fact table by dbt.

-- Q1. Monthly revenue and comparison with the previous month
with sales as (
    select d.year_month, f.line_revenue
    from analytics.fact_order_items f
    join analytics.dim_date d on d.date_key = f.order_date_key
    where f.order_status not in ('cancelled', 'refunded')
      and not f.is_suspect_date
),
monthly as (
    select year_month, round(sum(line_revenue), 2) as revenue
    from sales
    group by year_month
)
select
    year_month,
    revenue,
    lag(revenue) over (order by year_month) as previous_month_revenue,
    round(revenue - lag(revenue) over (order by year_month), 2) as change,
    round(
        100.0 * (revenue - lag(revenue) over (order by year_month))
        / nullif(lag(revenue) over (order by year_month), 0), 1
    ) as pct_change
from monthly
order by year_month;
-- Interpretation: (fill in after running)

-- Q2. Top 5 products by revenue within each category
with product_revenue as (
    select p.category_name, p.product_name, round(sum(f.line_revenue), 2) as revenue
    from analytics.fact_order_items f
    join analytics.dim_product p on p.product_key = f.product_key
    where f.order_status not in ('cancelled', 'refunded')
      and not f.is_suspect_date
    group by p.category_name, p.product_name
),
ranked as (
    select
        category_name,
        product_name,
        revenue,
        rank() over (partition by category_name order by revenue desc) as rank_in_category
    from product_revenue
)
select category_name, rank_in_category, product_name, revenue
from ranked
where rank_in_category <= 5
order by category_name, rank_in_category;
-- Interpretation: (fill in after running)

-- Q3. Customer lifetime value and tier (top third Gold, middle third Silver, rest Bronze)
with sales as (
    select f.customer_key, f.order_id, f.line_revenue
    from analytics.fact_order_items f
    where f.order_status not in ('cancelled', 'refunded')
      and not f.is_suspect_date
),
customer_value as (
    select
        c.customer_id,
        c.full_name,
        count(distinct s.order_id) as orders,
        coalesce(round(sum(s.line_revenue), 2), 0) as lifetime_value
    from analytics.dim_customer c
    left join sales s on s.customer_key = c.customer_key
    group by c.customer_id, c.full_name
)
select
    customer_id,
    full_name,
    orders,
    lifetime_value,
    case ntile(3) over (order by lifetime_value desc, customer_id)
        when 1 then 'Gold'
        when 2 then 'Silver'
        else 'Bronze'
    end as tier
from customer_value
order by lifetime_value desc, customer_id;
-- Interpretation: (fill in after running)

-- Q4. Payment success rate by payment method
-- Success rate = successful attempts / all attempts (pending and refunded count as not successful).
select
    payment_method,
    count(*) as attempts,
    count(*) filter (where is_successful) as successful,
    round(100.0 * count(*) filter (where is_successful) / count(*), 1) as success_rate_pct
from analytics.fact_payments
group by payment_method
order by success_rate_pct desc;
-- Interpretation: (fill in after running)

-- Q5. New versus returning customers each month
-- A customer is "new" in the month of their first counted purchase, "returning" in later months.
with customer_months as (
    select distinct f.customer_key, d.year_month
    from analytics.fact_order_items f
    join analytics.dim_date d on d.date_key = f.order_date_key
    where f.order_status not in ('cancelled', 'refunded')
      and not f.is_suspect_date
),
first_purchase as (
    select customer_key, min(year_month) as first_month
    from customer_months
    group by customer_key
)
select
    m.year_month,
    count(*) filter (where m.year_month = fp.first_month) as new_customers,
    count(*) filter (where m.year_month > fp.first_month) as returning_customers
from customer_months m
join first_purchase fp on fp.customer_key = m.customer_key
group by m.year_month
order by m.year_month;
-- Q1: Interpretation: Revenue rose from about 3.1-3.4M in February-March to a peak of 9.47M in October, roughly three times higher; the +964% in February and -29.5% in November come from partial months (data runs from 28 Jan to about 23 Nov).
-- Q2: Interpretation: Smart Watch is the top product overall at 4.52M, ahead of Blender (3.30M) and Dinner Set (3.29M); Books & Stationery is the weakest category, its best product earning 0.61M, less than half of any other category's best.
-- Q3: Interpretation: Gold customers have lifetime value of roughly 250K or more (top customer Halima Salami, 691K from 10 orders), Silver 138K-250K and Bronze below 138K; three customers have no counted purchases and sit in Bronze with 0.
-- Q4: Interpretation: Success rates are close, from 75.3% (card) to 79.6% (pay on delivery), so no method is clearly unreliable; the rate counts pending and refunded attempts as not successful.
-- Q5: Interpretation: New customers peak at 51 in February and fall to 12 in November while returning customers rise from 3 to 97 in October, because 297 of the 300 customers have already bought, so recent growth comes from repeat buyers.