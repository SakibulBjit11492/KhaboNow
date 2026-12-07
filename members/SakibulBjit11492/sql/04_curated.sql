-- 04_curated.sql : curated layer, Option B (dynamic table chain) (M4)
-- Rules: fully qualified names, no USE, safe to run twice.
-- OR REPLACE is allowed here: dynamic tables are derived objects
-- (their data is always recomputed from RAW).
--
--   RAW.ORDERS_RAW ──► CURATED.DT_ORDERS_LATEST ─────┐
--                                                    ├──► CURATED.ORDERS_CURATED
--   RAW.DELIVERIES_RAW ──► CURATED.DT_DELIVERIES_PARSED ┘

-- ---------------------------------------------------------------
-- 1. Latest event per order, by EVENT time (updated_ts), not load order.
--    Tie-breakers make the pick deterministic when the vendor re-sends
--    an identical row (same order_id + same updated_ts).
-- ---------------------------------------------------------------
CREATE OR REPLACE DYNAMIC TABLE KHABONOW_DB.CURATED.DT_ORDERS_LATEST
  TARGET_LAG = DOWNSTREAM
  WAREHOUSE  = KHABONOW_ETL_WH
AS
SELECT order_id, customer_id, restaurant, city, order_ts, status, amount, updated_ts
FROM KHABONOW_DB.RAW.ORDERS_RAW
QUALIFY ROW_NUMBER() OVER (
          PARTITION BY order_id
          ORDER BY updated_ts DESC, _loaded_at DESC, _source_file DESC, _row_number DESC
        ) = 1;

-- ---------------------------------------------------------------
-- 2. Parsed deliveries (the M3 query), one row per order:
--    re-sent delivery events collapse to one.
-- ---------------------------------------------------------------
CREATE OR REPLACE DYNAMIC TABLE KHABONOW_DB.CURATED.DT_DELIVERIES_PARSED
  TARGET_LAG = DOWNSTREAM
  WAREHOUSE  = KHABONOW_ETL_WH
AS
SELECT
    src:order_id::NUMBER                AS order_id,
    src:rider.id::VARCHAR               AS rider_id,
    src:rider.name::VARCHAR             AS rider_name,
    src:rider.vehicle::VARCHAR          AS vehicle,
    src:distance_km::NUMBER(6,1)        AS distance_km,
    src:pickup_ts::TIMESTAMP_NTZ        AS pickup_ts,
    src:dropoff_ts::TIMESTAMP_NTZ       AS dropoff_ts,
    DATEDIFF('minute', src:pickup_ts::TIMESTAMP_NTZ,
                       src:dropoff_ts::TIMESTAMP_NTZ) AS delivery_minutes,
    ARRAY_SIZE(src:items)               AS item_lines,
    src:rating::NUMBER                  AS rating
FROM KHABONOW_DB.RAW.DELIVERIES_RAW
QUALIFY ROW_NUMBER() OVER (
          PARTITION BY src:order_id::NUMBER
          ORDER BY src:dropoff_ts::TIMESTAMP_NTZ DESC, _loaded_at DESC, _source_file DESC
        ) = 1;

-- ---------------------------------------------------------------
-- 3. The contract table: one row per order, delivery columns only
--    for DELIVERED orders. Orders still in quarantine don't appear,
--    because we start FROM orders.
--    TARGET_LAG = 10 minutes keeps credits low on a trial account;
--    use ALTER DYNAMIC TABLE ... REFRESH to see changes immediately.
-- ---------------------------------------------------------------
CREATE OR REPLACE DYNAMIC TABLE KHABONOW_DB.CURATED.ORDERS_CURATED
  TARGET_LAG = '10 minutes'
  WAREHOUSE  = KHABONOW_ETL_WH
AS
SELECT
    o.order_id,
    o.customer_id,
    o.restaurant,
    o.city,
    o.order_ts,
    o.order_ts::DATE      AS order_date,
    o.status,
    o.amount,
    o.updated_ts,
    d.rider_id,
    d.rider_name,
    d.vehicle,
    d.distance_km,
    d.pickup_ts,
    d.dropoff_ts,
    d.delivery_minutes,
    d.item_lines,
    d.rating
FROM KHABONOW_DB.CURATED.DT_ORDERS_LATEST o
LEFT JOIN KHABONOW_DB.CURATED.DT_DELIVERIES_PARSED d
       ON d.order_id = o.order_id
      AND o.status = 'DELIVERED';
