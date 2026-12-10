-- Independent check of the ordered stage totals by reverse timestamp matching.
WITH stage_rows AS (
  SELECT user_pseudo_id AS uid, event_name, event_timestamp AS ts,
    ARRAY(SELECT DISTINCT p.value.int_value FROM UNNEST(event_params) AS p
      WHERE p.key='ga_session_id' AND p.value.int_value>0) AS sessions
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20201101' AND '20210131'
    AND event_name IN ('view_item','add_to_cart','begin_checkout','purchase')
), by_session AS (
  SELECT MIN(IF(event_name='view_item',ts,NULL)) AS first_view,
    MAX(IF(event_name='add_to_cart',ts,NULL)) AS last_cart,
    MAX(IF(event_name='begin_checkout',ts,NULL)) AS last_checkout,
    MAX(IF(event_name='purchase',ts,NULL)) AS last_purchase,
    ARRAY_AGG(STRUCT(event_name,ts)) AS events
  FROM stage_rows WHERE NULLIF(TRIM(uid),'') IS NOT NULL AND ARRAY_LENGTH(sessions)=1 AND ts IS NOT NULL
  GROUP BY uid, sessions[OFFSET(0)]
), before_checkout_or_purchase AS (
  SELECT *,
    (SELECT MAX(e.ts) FROM UNNEST(events) e WHERE e.event_name='add_to_cart' AND e.ts<last_checkout) AS cart_before_checkout,
    (SELECT MAX(e.ts) FROM UNNEST(events) e WHERE e.event_name='begin_checkout' AND e.ts<last_purchase) AS checkout_before_purchase
  FROM by_session WHERE first_view IS NOT NULL
), before_completed_purchase AS (
  SELECT *,
    (SELECT MAX(e.ts) FROM UNNEST(events) e WHERE e.event_name='add_to_cart' AND e.ts<checkout_before_purchase) AS cart_before_completed_purchase
  FROM before_checkout_or_purchase
)
SELECT COUNT(*) AS views, COUNTIF(last_cart>first_view) AS carts,
  COUNTIF(cart_before_checkout>first_view) AS checkouts,
  COUNTIF(cart_before_completed_purchase>first_view) AS purchases
FROM before_completed_purchase;
