-- Chapter 10: Dynamic tables
-- Declare the result, Snowflake keeps it fresh

USE ROLE ACCOUNTADMIN;
USE WAREHOUSE HICHAM_ERRIHANI_WH;
USE SCHEMA HICHAM_ERRIHANI_DB.MARTS;
-- 1. Declare the result, give a target lag: Snowflake keeps it fresh
CREATE OR REPLACE DYNAMIC TABLE HICHAM_ERRIHANI_DB.MARTS.DT_DAILY_CATEGORY_SALES
  TARGET_LAG = '1 hour'
  WAREHOUSE = HICHAM_ERRIHANI_WH
AS
SELECT o.order_date, p.category,
       COUNT(*) AS order_lines, SUM(i.quantity) AS units, SUM(i.line_amount) AS revenue
FROM HICHAM_ERRIHANI_DB.CLEAN.ORDERS o
JOIN HICHAM_ERRIHANI_DB.CLEAN.ORDER_ITEMS i ON i.order_id = o.order_id
JOIN HICHAM_ERRIHANI_DB.CLEAN.PRODUCTS p ON p.product_id = i.product_id
WHERE o.status <> 'CANCELLED'
GROUP BY o.order_date, p.category;

-- 2. Event items straight from the raw JSON, no stream or task needed
USE ROLE ACCOUNTADMIN;
GRANT USAGE, CREATE DYNAMIC TABLE ON SCHEMA HICHAM_ERRIHANI_DB.CLEAN TO ROLE ACCOUNTADMIN;
GRANT SELECT ON ALL TABLES IN SCHEMA HICHAM_ERRIHANI_DB.RAW TO ROLE ACCOUNTADMIN;
GRANT USAGE ON WAREHOUSE HICHAM_ERRIHANI_WH TO ROLE ACCOUNTADMIN;
CREATE OR REPLACE DYNAMIC TABLE HICHAM_ERRIHANI_DB.CLEAN.DT_EVENT_ITEMS
  TARGET_LAG = '1 hour'
  WAREHOUSE = HICHAM_ERRIHANI_WH
AS
SELECT e.v:event_id::STRING AS event_id,
       e.v:event_ts::TIMESTAMP_NTZ AS event_ts,
       e.v:event_type::STRING AS event_type,
       i.value:product_id::NUMBER AS product_id,
       TRY_TO_NUMBER(i.value:qty::STRING) AS qty
FROM HICHAM_ERRIHANI_DB.RAW.EVENTS e,
     LATERAL FLATTEN(INPUT => e.v:items) i;
SHOW DYNAMIC TABLES IN SCHEMA HICHAM_ERRIHANI_DB.CLEAN;
SELECT * FROM HICHAM_ERRIHANI_DB.CLEAN.DT_EVENT_ITEMS LIMIT 10;
SHOW DYNAMIC TABLES IN DATABASE HICHAM_ERRIHANI_DB
  ->> SELECT "name", "schema_name", "target_lag", "refresh_mode", "scheduling_state", "rows" FROM $1;
SELECT * FROM HICHAM_ERRIHANI_DB.MARTS.DT_DAILY_CATEGORY_SALES
ORDER BY order_date, revenue DESC
LIMIT 10;

-- 3. Ask for incremental refresh explicitly
CREATE OR REPLACE DYNAMIC TABLE HICHAM_ERRIHANI_DB.MARTS.DT_DAILY_CATEGORY_SALES
  TARGET_LAG = '1 hour'
  WAREHOUSE = HICHAM_ERRIHANI_WH
  REFRESH_MODE = INCREMENTAL
AS
SELECT o.order_date, p.category,
       COUNT(*) AS order_lines, SUM(i.quantity) AS units, SUM(i.line_amount) AS revenue
FROM HICHAM_ERRIHANI_DB.CLEAN.ORDERS o
JOIN HICHAM_ERRIHANI_DB.CLEAN.ORDER_ITEMS i ON i.order_id = o.order_id
JOIN HICHAM_ERRIHANI_DB.CLEAN.PRODUCTS p ON p.product_id = i.product_id
WHERE o.status <> 'CANCELLED'
GROUP BY o.order_date, p.category;
-- 4. A late cancellation: the biggest Electronics order of 3rd November
SELECT o.order_id, o.order_date, o.status, p.category, i.line_amount
FROM HICHAM_ERRIHANI_DB.CLEAN.ORDERS o
JOIN HICHAM_ERRIHANI_DB.CLEAN.ORDER_ITEMS i ON i.order_id = o.order_id
JOIN HICHAM_ERRIHANI_DB.CLEAN.PRODUCTS p ON p.product_id = i.product_id
WHERE o.order_date = '2026-11-03' AND p.category = 'Electronics' AND o.status = 'PLACED'
ORDER BY i.line_amount DESC
LIMIT 3;
SELECT * FROM HICHAM_ERRIHANI_DB.MARTS.DT_DAILY_CATEGORY_SALES
WHERE order_date = '2026-11-03' AND category = 'Electronics';
UPDATE HICHAM_ERRIHANI_DB.CLEAN.ORDERS
SET status = 'CANCELLED', updated_at = '2026-11-03 23:15:00'
WHERE order_id = 502984;
-- 5. Refresh now (normally it happens on its own within the target lag)
ALTER DYNAMIC TABLE HICHAM_ERRIHANI_DB.MARTS.DT_DAILY_CATEGORY_SALES REFRESH;
SELECT * FROM HICHAM_ERRIHANI_DB.MARTS.DT_DAILY_CATEGORY_SALES
WHERE order_date = '2026-11-03' AND category = 'Electronics';
SELECT name, state, refresh_action, refresh_trigger, data_timestamp
FROM TABLE(INFORMATION_SCHEMA.DYNAMIC_TABLE_REFRESH_HISTORY(
  NAME => 'HICHAM_ERRIHANI_DB.MARTS.DT_DAILY_CATEGORY_SALES'
))
ORDER BY data_timestamp;
-- 6. Suspend them to save credits
ALTER DYNAMIC TABLE HICHAM_ERRIHANI_DB.MARTS.DT_DAILY_CATEGORY_SALES SUSPEND;
ALTER DYNAMIC TABLE HICHAM_ERRIHANI_DB.CLEAN.DT_EVENT_ITEMS SUSPEND;
