-- 05_consume_and_security.sql : consumption layer + analyst role (M6)
-- Rules: fully qualified names, no USE, safe to run twice.
-- Run as ACCOUNTADMIN (needed for CREATE ROLE and GRANT ROLE TO USER).

-- ---------------------------------------------------------------
-- 1. Secure view: one row per city per day, no customer-level columns.
--    SECURE hides the definition (how the numbers are calculated) from
--    non-owners. COPY GRANTS keeps the SELECT grant when the view is replaced.
-- ---------------------------------------------------------------
CREATE OR REPLACE SECURE VIEW KHABONOW_DB.CONSUME.V_CITY_DAILY_KPIS
  COPY GRANTS
  COMMENT = 'Daily KPIs per city for City Operations'
AS
SELECT
    city,
    order_date,
    COUNT(*)                                                   AS total_orders,
    COUNT_IF(status = 'DELIVERED')                             AS delivered_orders,
    COUNT_IF(status = 'CANCELLED')                             AS cancelled_orders,
    SUM(IFF(status = 'DELIVERED', amount, 0))::NUMBER(12,2)    AS delivered_revenue,
    ROUND(AVG(IFF(status = 'DELIVERED', delivery_minutes, NULL)), 1) AS avg_delivery_minutes,
    ROUND(AVG(IFF(status = 'DELIVERED', rating, NULL)), 2)     AS avg_rating
FROM KHABONOW_DB.CURATED.ORDERS_CURATED
GROUP BY city, order_date;

-- ---------------------------------------------------------------
-- 2. Analyst role: least privilege.
--    Best practice: custom roles roll up to SYSADMIN, so admins keep
--    control of everything the role can see.
-- ---------------------------------------------------------------
CREATE ROLE IF NOT EXISTS KHABONOW_ANALYST
  COMMENT = 'City Operations analysts: read V_CITY_DAILY_KPIS only';
GRANT ROLE KHABONOW_ANALYST TO ROLE SYSADMIN;

-- Compute: the BI warehouse only (never the ETL one)
GRANT USAGE ON WAREHOUSE KHABONOW_BI_WH TO ROLE KHABONOW_ANALYST;

-- The path to the view: database -> schema -> view
GRANT USAGE  ON DATABASE KHABONOW_DB                       TO ROLE KHABONOW_ANALYST;
GRANT USAGE  ON SCHEMA   KHABONOW_DB.CONSUME               TO ROLE KHABONOW_ANALYST;
GRANT SELECT ON VIEW     KHABONOW_DB.CONSUME.V_CITY_DAILY_KPIS TO ROLE KHABONOW_ANALYST;
-- Deliberately NOT granted: RAW, CURATED, LANDING, OPS schemas, KHABONOW_ETL_WH.

-- ---------------------------------------------------------------
-- 3. Assigning the role to people is NOT done here: which users get it
--    differs per environment. Done once by hand in a worksheet:
--      SET me = CURRENT_USER();
--      GRANT ROLE KHABONOW_ANALYST TO USER IDENTIFIER($me);
--    (Session variables like $me don't work inside EXECUTE IMMEDIATE FROM.)
-- ---------------------------------------------------------------
