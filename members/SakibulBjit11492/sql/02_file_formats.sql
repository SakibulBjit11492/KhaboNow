-- 02_file_formats.sql : file formats (OR REPLACE is fine: formats hold no data)

CREATE OR REPLACE FILE FORMAT KHABONOW_DB.RAW.FF_ORDERS_CSV
  TYPE = CSV
  SKIP_HEADER = 1
  FIELD_OPTIONALLY_ENCLOSED_BY = '"'
  TRIM_SPACE = TRUE
  EMPTY_FIELD_AS_NULL = TRUE;

-- JSON format for deliveries: added in M2
