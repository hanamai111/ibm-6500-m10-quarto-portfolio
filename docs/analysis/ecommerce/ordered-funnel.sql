-- Ordered session-level funnel. US location. Export only the aggregate result.
WITH raw AS (
 SELECT _TABLE_SUFFIX AS day, user_pseudo_id AS uid, event_name, event_timestamp AS ts,
   ARRAY(SELECT DISTINCT p.value.int_value FROM UNNEST(event_params) p WHERE p.key='ga_session_id' AND p.value.int_value > 0) AS ids,
   COALESCE(NULLIF(TRIM(device.category),''),'unknown') AS device,
   NULLIF(TRIM(ecommerce.transaction_id),'') AS transaction_id
 FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
 WHERE _TABLE_SUFFIX BETWEEN '20201101' AND '20210131'
   AND event_name IN ('view_item','add_to_cart','begin_checkout','purchase')
), valid AS (
 SELECT DISTINCT uid, ids[OFFSET(0)] AS sid, event_name, ts, device
 FROM raw WHERE NULLIF(TRIM(uid),'') IS NOT NULL AND ARRAY_LENGTH(ids)=1 AND ts IS NOT NULL
), views AS (
 SELECT uid,sid,MIN(ts) AS view_ts, ARRAY_AGG(device ORDER BY ts, device LIMIT 1)[OFFSET(0)] AS device
 FROM valid WHERE event_name='view_item' GROUP BY uid,sid
), carts AS (
 SELECT v.uid,v.sid,MIN(e.ts) AS cart_ts FROM views v JOIN valid e USING(uid,sid)
 WHERE e.event_name='add_to_cart' AND e.ts>v.view_ts GROUP BY v.uid,v.sid
), checkouts AS (
 SELECT c.uid,c.sid,MIN(e.ts) AS checkout_ts FROM carts c JOIN valid e USING(uid,sid)
 WHERE e.event_name='begin_checkout' AND e.ts>c.cart_ts GROUP BY c.uid,c.sid
), purchases AS (
 SELECT c.uid,c.sid,MIN(e.ts) AS purchase_ts FROM checkouts c JOIN valid e USING(uid,sid)
 WHERE e.event_name='purchase' AND e.ts>c.checkout_ts GROUP BY c.uid,c.sid
), device_counts AS (
 SELECT IF(GROUPING(device)=1,'ALL',device) AS segment, COUNT(*) AS views, COUNT(cart_ts) AS carts,
 COUNT(checkout_ts) AS checkouts,COUNT(purchase_ts) AS purchases
 FROM views LEFT JOIN carts USING(uid,sid) LEFT JOIN checkouts USING(uid,sid) LEFT JOIN purchases USING(uid,sid)
 GROUP BY GROUPING SETS ((device),())
), raw_checks AS (
 SELECT COUNT(DISTINCT day) AS observed_days, COUNT(*) AS raw_stage_events,
 COUNTIF(NULLIF(TRIM(uid),'') IS NULL OR ARRAY_LENGTH(ids)!=1 OR ts IS NULL) AS excluded_events,
 COUNTIF(event_name='purchase') AS purchase_events,
 COUNTIF(event_name='purchase' AND (transaction_id IS NULL OR LOWER(transaction_id) IN ('(not set)','<other>'))) AS unusable_purchase_txn,
 COUNT(DISTINCT IF(event_name='purchase' AND LOWER(transaction_id) NOT IN ('(not set)','<other>'),transaction_id,NULL)) AS distinct_purchase_txn
 FROM raw
), valid_checks AS (
 SELECT COUNT(*) AS distinct_valid_stage_rows,
 (SELECT COUNT(*) FROM (SELECT DISTINCT uid,sid FROM valid WHERE event_name='purchase')) AS purchasing_sessions,
 (SELECT COUNT(*) FROM (SELECT uid,sid,ts FROM valid GROUP BY uid,sid,ts HAVING COUNT(DISTINCT event_name)>1)) AS different_stages_at_same_time
 FROM valid
)
SELECT * FROM device_counts CROSS JOIN raw_checks CROSS JOIN valid_checks
ORDER BY IF(segment='ALL',0,1),views DESC,segment;
