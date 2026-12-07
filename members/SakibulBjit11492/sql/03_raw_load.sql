-- 03_raw_load.sql : raw layer (M2)
-- Rules: fully qualified names, no USE, safe to run twice.
-- Run with warehouse KHABONOW_ETL_WH selected in the worksheet.

-- ---------------------------------------------------------------
-- 1. Raw tables: IF NOT EXISTS, never OR REPLACE (they hold loaded data
--    and their 64-day load metadata)
-- ---------------------------------------------------------------
CREATE TABLE IF NOT EXISTS KHABONOW_DB.RAW.ORDERS_RAW (
    order_id      NUMBER,
    customer_id   VARCHAR,
    restaurant    VARCHAR,
    city          VARCHAR,
    order_ts      TIMESTAMP_NTZ,
    status        VARCHAR,
    amount        NUMBER(10,2),
    updated_ts    TIMESTAMP_NTZ,
    _source_file  VARCHAR,
    _row_number   NUMBER,
    _loaded_at    TIMESTAMP_LTZ
);

CREATE TABLE IF NOT EXISTS KHABONOW_DB.RAW.DELIVERIES_RAW (
    src           VARIANT,
    _source_file  VARCHAR,
    _loaded_at    TIMESTAMP_LTZ
);

-- ---------------------------------------------------------------
-- 2. Load orders: transform during load to capture lineage.
--    ON_ERROR = CONTINUE: load good rows, skip bad ones (quarantined below).
-- ---------------------------------------------------------------
COPY INTO KHABONOW_DB.RAW.ORDERS_RAW
    (order_id, customer_id, restaurant, city, order_ts, status, amount, updated_ts,
     _source_file, _row_number, _loaded_at)
FROM (
    SELECT $1, $2, $3, $4, $5, $6, $7, $8,
           METADATA$FILENAME, METADATA$FILE_ROW_NUMBER, CURRENT_TIMESTAMP()
    FROM @KHABONOW_DB.LANDING.VENDOR_DROP/orders/
)
FILE_FORMAT = (FORMAT_NAME = 'KHABONOW_DB.RAW.FF_ORDERS_CSV')
ON_ERROR = CONTINUE;

-- ---------------------------------------------------------------
-- 3. Load deliveries: whole JSON object into one VARIANT column.
-- ---------------------------------------------------------------
COPY INTO KHABONOW_DB.RAW.DELIVERIES_RAW (src, _source_file, _loaded_at)
FROM (
    SELECT $1, METADATA$FILENAME, CURRENT_TIMESTAMP()
    FROM @KHABONOW_DB.LANDING.VENDOR_DROP/deliveries/
)
FILE_FORMAT = (FORMAT_NAME = 'KHABONOW_DB.RAW.FF_DELIVERIES_JSON')
ON_ERROR = ABORT_STATEMENT;

-- ---------------------------------------------------------------
-- 4. Quarantine: rebuilt from the staged files on every run
--    (OR REPLACE is fine: it is derived, so re-runs never duplicate it).
--    VALIDATE() can't be used because our COPY transforms data.
-- ---------------------------------------------------------------
CREATE OR REPLACE TABLE KHABONOW_DB.RAW.ORDERS_REJECTED AS
SELECT
    METADATA$FILENAME        AS _source_file,
    METADATA$FILE_ROW_NUMBER AS _row_number,
    $1 AS order_id_raw, $2 AS customer_id_raw, $3 AS restaurant_raw, $4 AS city_raw,
    $5 AS order_ts_raw, $6 AS status_raw,      $7 AS amount_raw,     $8 AS updated_ts_raw,
    CASE
        WHEN TRY_TO_NUMBER($1) IS NULL                              THEN 'order_id is not a number'
        WHEN TRY_TO_TIMESTAMP_NTZ($5, 'YYYY-MM-DD HH24:MI:SS') IS NULL THEN 'order_ts is not a valid timestamp'
        WHEN TRY_TO_NUMBER($7, 10, 2) IS NULL                       THEN 'amount is not a number'
        WHEN TRY_TO_TIMESTAMP_NTZ($8, 'YYYY-MM-DD HH24:MI:SS') IS NULL THEN 'updated_ts is not a valid timestamp'
    END AS reason,
    CURRENT_TIMESTAMP() AS _checked_at
FROM @KHABONOW_DB.LANDING.VENDOR_DROP/orders/
    (FILE_FORMAT => 'KHABONOW_DB.RAW.FF_ORDERS_CSV')
WHERE TRY_TO_NUMBER($1) IS NULL
   OR TRY_TO_TIMESTAMP_NTZ($5, 'YYYY-MM-DD HH24:MI:SS') IS NULL
   OR TRY_TO_NUMBER($7, 10, 2) IS NULL
   OR TRY_TO_TIMESTAMP_NTZ($8, 'YYYY-MM-DD HH24:MI:SS') IS NULL;

-- ---------------------------------------------------------------
-- 5. Check counts (batch 1: 47 / 31 / 3)
-- ---------------------------------------------------------------
SELECT 'ORDERS_RAW' AS tbl, COUNT(*) AS n FROM KHABONOW_DB.RAW.ORDERS_RAW
UNION ALL SELECT 'DELIVERIES_RAW', COUNT(*) FROM KHABONOW_DB.RAW.DELIVERIES_RAW
UNION ALL SELECT 'ORDERS_REJECTED', COUNT(*) FROM KHABONOW_DB.RAW.ORDERS_REJECTED;
