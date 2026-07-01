create database practice;
use practice;
show tables;
select * from user_events
limit 10;
drop table user_events;

SELECT 
    STR_TO_DATE(event_date, '%Y-%m-%d %H:%i:%s.%f') AS converted_datetime
FROM user_events;

-- define sales funnel & the different steps

with funnel_stage as(

select 
count(distinct case when event_type='page_view' then user_id end ) as stage1_views,
count(distinct case when event_type='add_to_cart' then user_id end) as stage2_Cart,
count(distinct case when event_type='checkout_start' then user_id end) as stage3_Chekout,
count(distinct case when event_type='payment_info' then user_id end) as stage4_Payment,
count(distinct case when event_type='purchase' then user_id end) as stage5_Purchase

from user_events
WHERE event_date >= DATE_SUB(CURRENT_DATE(), INTERVAL 30 DAY)
) 

select * from  funnel_stage;

-- conversion rate through the funnels

WITH funnel_stage AS (
    SELECT 
        COUNT(DISTINCT CASE 
            WHEN event_type = 'page_view' THEN user_id 
        END) AS stage1_views,

        COUNT(DISTINCT CASE 
            WHEN event_type = 'add_to_cart' THEN user_id 
        END) AS stage2_cart,

        COUNT(DISTINCT CASE 
            WHEN event_type = 'checkout_start' THEN user_id 
        END) AS stage3_checkout,

        COUNT(DISTINCT CASE 
            WHEN event_type = 'payment_info' THEN user_id 
        END) AS stage4_payment,

        COUNT(DISTINCT CASE 
            WHEN event_type = 'purchase' THEN user_id 
        END) AS stage5_purchase

    FROM user_events
    -- WHERE STR_TO_DATE(event_date, '%Y-%m-%d %H:%i:%s.%f') 
        --  >= NOW() - INTERVAL 30 DAY
)

SELECT 
    stage1_views,
    stage2_cart,
    ROUND(stage2_cart * 100.0 / stage1_views, 2) AS view_to_cart_rate,

    stage3_checkout,
    ROUND(stage3_checkout * 100.0 / stage2_cart, 2) AS cart_to_checkout_rate,

    stage4_payment,
    ROUND(stage4_payment * 100.0 / stage3_checkout, 2) AS payment_to_checkout_rate,

    stage5_purchase,
    ROUND(stage5_purchase * 100.0 / stage4_payment, 2) AS purchase_to_payment_rate,

    ROUND(stage5_purchase * 100.0 / stage1_views, 2) AS overall_conversion_rate

FROM funnel_stage;

-- funel by source
WITH source_funnel AS (
    SELECT
        traffic_source, 
        COUNT(DISTINCT CASE 
            WHEN event_type = 'page_view' THEN user_id 
        END) AS views,

        COUNT(DISTINCT CASE 
            WHEN event_type = 'add_to_cart' THEN user_id 
        END) AS cart,

        COUNT(DISTINCT CASE 
            WHEN event_type = 'purchase' THEN user_id 
        END) AS purchases

    FROM user_events
    GROUP BY traffic_source
)

SELECT 
    traffic_source,
    views,
    cart,
    purchases,

    ROUND(cart * 100.0 / views, 2) 
        AS cart_conversion_rate,

    ROUND(purchases * 100.0 / cart, 2) 
        AS purchase_to_cart_conversion_rate,

    ROUND(purchases * 100.0 / views, 2) 
        AS views_to_purchases_conversion_rate

FROM source_funnel
ORDER BY purchases DESC;

-- time to conversion analysis

WITH user_journey AS (
    SELECT
        user_id, 
        Min( CASE WHEN event_type ='page_view' THEN event_date END) AS view_time,
        Min(CASE WHEN event_type = 'add_to_cart' THEN event_date END) AS cart_time,
        Min(CASE WHEN event_type = 'purchase' THEN event_date  END) AS purchases_time
    FROM user_events
    GROUP BY user_id
    having min(case when event_type='purchase' then event_date end) IS Not Null
)
SELECT 
    COUNT(*) AS converted_users,
    ROUND(AVG(DATEDIFF(cart_time, view_time)), 2) AS avg_to_cart_days,

    ROUND(AVG(DATEDIFF(purchases_time, view_time)), 2) AS avg_to_purchase_days,

    ROUND(AVG(DATEDIFF(purchases_time, cart_time)), 2) AS avg_total_days

FROM user_journey;

-- revenue funnel analysis

WITH funnel_revenue AS (
    SELECT
         
        count( distinct CASE WHEN event_type ='page_view' THEN user_id END) AS total_visitors,
        count( distinct case when event_type='purchase' then user_id END) as total_buyers,
        sum(case when event_type='purchase'then amount end) as total_revenue,
        count(case when event_type='purchase' then 1 end) as total_orders
    FROM user_events
    )
    
    select
    total_visitors,total_buyers,total_orders,total_revenue,
    total_revenue/total_orders as avg_order_value,
    total_revenue/total_buyers as revenue_per_buyer,
    total_revenue/total_visitors as revenue_per_visitors
    from funnel_revenue;