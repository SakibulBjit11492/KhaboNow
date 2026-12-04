-- 01_setup.sql : database, schemas, warehouses, stage
-- Rules: fully qualified names, no USE, safe to run twice

CREATE DATABASE IF NOT EXISTS KHABONOW_DB;
CREATE SCHEMA IF NOT EXISTS KHABONOW_DB.LANDING;   -- vendor files arrive here
CREATE SCHEMA IF NOT EXISTS KHABONOW_DB.RAW;       -- loaded as-is
CREATE SCHEMA IF NOT EXISTS KHABONOW_DB.CURATED;   -- cleaned, 1 row per order
CREATE SCHEMA IF NOT EXISTS KHABONOW_DB.CONSUME;   -- what analysts see
CREATE SCHEMA IF NOT EXISTS KHABONOW_DB.OPS;       -- Git repo object lives here

-- ETL warehouse: loads files + refreshes dynamic tables
CREATE WAREHOUSE IF NOT EXISTS KHABONOW_ETL_WH
  WAREHOUSE_SIZE = 'XSMALL'
  AUTO_SUSPEND = 60
  AUTO_RESUME = TRUE
  INITIALLY_SUSPENDED = TRUE;

-- BI warehouse: only for analysts reading the view
CREATE WAREHOUSE IF NOT EXISTS KHABONOW_BI_WH
  WAREHOUSE_SIZE = 'XSMALL'
  AUTO_SUSPEND = 60
  AUTO_RESUME = TRUE
  INITIALLY_SUSPENDED = TRUE;

-- Internal stage with a directory table
CREATE STAGE IF NOT EXISTS KHABONOW_DB.LANDING.VENDOR_DROP
  DIRECTORY = (ENABLE = TRUE)
  COMMENT = 'QuickRider Logistics file drop';
