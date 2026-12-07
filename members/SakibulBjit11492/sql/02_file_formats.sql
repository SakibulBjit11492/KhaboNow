-- 02_file_formats.sql : file formats (OR REPLACE is fine: formats hold no data)

CREATE OR REPLACE FILE FORMAT KHABONOW_DB.RAW.FF_ORDERS_CSV
  TYPE = CSV
  SKIP_HEADER = 1
  FIELD_OPTIONALLY_ENCLOSED_BY = '"'
  TRIM_SPACE = TRUE
  EMPTY_FIELD_AS_NULL = TRUE
  TIMESTAMP_FORMAT = 'YYYY-MM-DD HH24:MI:SS';

-- JSON format for deliveries.
-- 1 Dec files: one object per line. From 2 Dec: one big JSON array per file.
-- STRIP_OUTER_ARRAY = TRUE turns each array element into its own row,
-- and does nothing to files that have no outer array, so it handles both.
CREATE OR REPLACE FILE FORMAT KHABONOW_DB.RAW.FF_DELIVERIES_JSON
  TYPE = JSON
  STRIP_OUTER_ARRAY = TRUE;
