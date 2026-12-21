-- Chapter 8: Streams & incremental loads
-- Process only what is new since the last run

USE ROLE ACCOUNTADMIN;
USE WAREHOUSE HICHAM_ERRIHANI_WH;
USE SCHEMA HICHAM_ERRIHANI_DB.RAW;

USE ROLE ACCOUNTADMIN;
GRANT CREATE STREAM ON SCHEMA HICHAM_ERRIHANI_DB.RAW TO ROLE ACCOUNTADMIN;

GRANT SELECT ON ALL TABLES IN SCHEMA HICHAM_ERRIHANI_DB.RAW TO ROLE ACCOUNTADMIN;

-- 1. A stream records every new row that lands in its table

CREATE OR REPLACE STREAM HICHAM_ERRIHANI_DB.RAW.ORDERS_STREAM ON TABLE HICHAM_ERRIHANI_DB.RAW.ORDERS APPEND_ONLY = TRUE;
CREATE OR REPLACE STREAM HICHAM_ERRIHANI_DB.RAW.ORDER_ITEMS_STREAM ON TABLE HICHAM_ERRIHANI_DB.RAW.ORDER_ITEMS APPEND_ONLY = TRUE;
CREATE OR REPLACE STREAM HICHAM_ERRIHANI_DB.RAW.CUSTOMERS_STREAM ON TABLE HICHAM_ERRIHANI_DB.RAW.CUSTOMERS APPEND_ONLY = TRUE;
CREATE OR REPLACE STREAM HICHAM_ERRIHANI_DB.RAW.PRODUCTS_STREAM ON TABLE HICHAM_ERRIHANI_DB.RAW.PRODUCTS APPEND_ONLY = TRUE;
CREATE OR REPLACE STREAM HICHAM_ERRIHANI_DB.RAW.EVENTS_STREAM ON TABLE HICHAM_ERRIHANI_DB.RAW.EVENTS APPEND_ONLY = TRUE;

SHOW STREAMS IN SCHEMA HICHAM_ERRIHANI_DB.RAW;

SELECT SYSTEM$STREAM_HAS_DATA('HICHAM_ERRIHANI_DB.RAW.ORDERS_STREAM') AS has_data;
SELECT COUNT(*) AS rows_in_stream FROM HICHAM_ERRIHANI_DB.RAW.ORDERS_STREAM;

SELECT SYSTEM$STREAM_HAS_DATA('HICHAM_ERRIHANI_DB.RAW.ORDERS_STREAM') AS has_data;
USE ROLE ACCOUNTADMIN;
USE WAREHOUSE HICHAM_ERRIHANI_WH;
USE SCHEMA HICHAM_ERRIHANI_DB.RAW;

-- 2. Day 2 files have landed
LIST @HICHAM_ERRIHANI_DB.RAW.LANDING;

-- 3. The same COPY commands: only the new files are loaded
COPY INTO HICHAM_ERRIHANI_DB.RAW.CUSTOMERS FROM @HICHAM_ERRIHANI_DB.RAW.LANDING
  PATTERN = '.*customers_.*[.]csv' FILE_FORMAT = (FORMAT_NAME = 'HICHAM_ERRIHANI_DB.RAW.CSV_FF');

COPY INTO HICHAM_ERRIHANI_DB.RAW.PRODUCTS FROM @HICHAM_ERRIHANI_DB.RAW.LANDING
  PATTERN = '.*products_.*[.]csv' FILE_FORMAT = (FORMAT_NAME = 'HICHAM_ERRIHANI_DB.RAW.CSV_FF');

COPY INTO HICHAM_ERRIHANI_DB.RAW.ORDERS FROM @HICHAM_ERRIHANI_DB.RAW.LANDING
  PATTERN = '.*orders_.*[.]csv' FILE_FORMAT = (FORMAT_NAME = 'HICHAM_ERRIHANI_DB.RAW.CSV_FF')
  ON_ERROR = CONTINUE;

COPY INTO HICHAM_ERRIHANI_DB.RAW.ORDER_ITEMS FROM @HICHAM_ERRIHANI_DB.RAW.LANDING
  PATTERN = '.*order_items_.*[.]csv' FILE_FORMAT = (FORMAT_NAME = 'HICHAM_ERRIHANI_DB.RAW.CSV_FF')
  ON_ERROR = CONTINUE;

COPY INTO HICHAM_ERRIHANI_DB.RAW.EVENTS FROM @HICHAM_ERRIHANI_DB.RAW.LANDING
  PATTERN = '.*events_.*[.]json' FILE_FORMAT = (FORMAT_NAME = 'HICHAM_ERRIHANI_DB.RAW.JSON_FF');

-- 4. What is waiting in the streams?
SELECT 'ORDERS_STREAM' AS stream_name, COUNT(*) AS new_rows FROM HICHAM_ERRIHANI_DB.RAW.ORDERS_STREAM UNION ALL
SELECT 'ORDER_ITEMS_STREAM', COUNT(*) FROM HICHAM_ERRIHANI_DB.RAW.ORDER_ITEMS_STREAM UNION ALL
SELECT 'CUSTOMERS_STREAM', COUNT(*) FROM HICHAM_ERRIHANI_DB.RAW.CUSTOMERS_STREAM UNION ALL
SELECT 'PRODUCTS_STREAM', COUNT(*) FROM HICHAM_ERRIHANI_DB.RAW.PRODUCTS_STREAM UNION ALL
SELECT 'EVENTS_STREAM', COUNT(*) FROM HICHAM_ERRIHANI_DB.RAW.EVENTS_STREAM;

SELECT order_id, status, updated_at, METADATA$ACTION, METADATA$ISUPDATE
FROM HICHAM_ERRIHANI_DB.RAW.ORDERS_STREAM
LIMIT 10;

SELECT status, COUNT(*) AS rows_in_stream
FROM HICHAM_ERRIHANI_DB.RAW.ORDERS_STREAM
GROUP BY status
ORDER BY rows_in_stream DESC;

-- 5. MERGE the stream into CLEAN: new orders are inserted, status changes are updated
MERGE INTO HICHAM_ERRIHANI_DB.CLEAN.ORDERS t
USING (
  SELECT order_id, customer_id, order_ts, order_ts::DATE AS order_date,
         status, payment_method, shipping_city, updated_at
  FROM HICHAM_ERRIHANI_DB.RAW.ORDERS_STREAM
  QUALIFY ROW_NUMBER() OVER (PARTITION BY order_id ORDER BY updated_at DESC) = 1
) s
ON t.order_id = s.order_id
WHEN MATCHED AND s.updated_at > t.updated_at THEN
  UPDATE SET status = s.status, updated_at = s.updated_at
WHEN NOT MATCHED THEN
  INSERT (order_id, customer_id, order_ts, order_date, status, payment_method, shipping_city, updated_at)
  VALUES (s.order_id, s.customer_id, s.order_ts, s.order_date, s.status, s.payment_method, s.shipping_city, s.updated_at);

-- 6. Reading a stream inside DML moves it forward: it is empty again
SELECT COUNT(*) AS rows_in_stream FROM HICHAM_ERRIHANI_DB.RAW.ORDERS_STREAM;

-- 7. The other streams
MERGE INTO HICHAM_ERRIHANI_DB.CLEAN.CUSTOMERS t
USING (
  SELECT customer_id, first_name, last_name, first_name || ' ' || last_name AS full_name,
         LOWER(email) AS email, SPLIT_PART(email, '@', 2) AS email_domain,
         phone, city, state, signup_date, updated_at
  FROM HICHAM_ERRIHANI_DB.RAW.CUSTOMERS_STREAM
  QUALIFY ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY updated_at DESC) = 1
) s
ON t.customer_id = s.customer_id
WHEN MATCHED AND s.updated_at > t.updated_at THEN
  UPDATE SET email = s.email, email_domain = s.email_domain, phone = s.phone,
             city = s.city, state = s.state, updated_at = s.updated_at
WHEN NOT MATCHED THEN
  INSERT VALUES (s.customer_id, s.first_name, s.last_name, s.full_name, s.email, s.email_domain,
                 s.phone, s.city, s.state, s.signup_date, s.updated_at);

MERGE INTO HICHAM_ERRIHANI_DB.CLEAN.PRODUCTS t
USING HICHAM_ERRIHANI_DB.RAW.PRODUCTS_STREAM s
ON t.product_id = s.product_id
WHEN MATCHED AND s.updated_at > t.updated_at THEN
  UPDATE SET unit_price = s.unit_price, updated_at = s.updated_at
WHEN NOT MATCHED THEN
  INSERT VALUES (s.product_id, s.product_name, s.category, s.brand, s.unit_price, s.updated_at);

INSERT INTO HICHAM_ERRIHANI_DB.CLEAN.ORDER_ITEMS
SELECT order_item_id, order_id, product_id, quantity, unit_price, discount_pct,
       ROUND(quantity * unit_price * (1 - discount_pct / 100), 2)
FROM HICHAM_ERRIHANI_DB.RAW.ORDER_ITEMS_STREAM;

INSERT INTO HICHAM_ERRIHANI_DB.CLEAN.EVENTS
SELECT v:event_id::STRING, v:event_ts::TIMESTAMP_NTZ, v:event_type::STRING, v:session_id::STRING,
       v:page::STRING, v:user.customer_id::NUMBER, v:user.device.type::STRING,
       v:user.device.os::STRING, v:order_id::NUMBER
FROM HICHAM_ERRIHANI_DB.RAW.EVENTS_STREAM;

SELECT status, COUNT(*) AS orders
FROM HICHAM_ERRIHANI_DB.CLEAN.ORDERS
GROUP BY status
ORDER BY orders DESC;

-- 8. Marts: the same SCD2 MERGE now sees real changes
USE SCHEMA HICHAM_ERRIHANI_DB.MARTS;

MERGE INTO HICHAM_ERRIHANI_DB.MARTS.DIM_CUSTOMER d
USING (
  SELECT s.customer_id AS merge_key, s.* FROM HICHAM_ERRIHANI_DB.MARTS.STG_CUSTOMER s
  UNION ALL
  SELECT NULL AS merge_key, s.* FROM HICHAM_ERRIHANI_DB.MARTS.STG_CUSTOMER s
  JOIN HICHAM_ERRIHANI_DB.MARTS.DIM_CUSTOMER d
    ON d.customer_id = s.customer_id AND d.is_current AND d.hash_diff <> s.hash_diff
) s
ON d.customer_id = s.merge_key AND d.is_current
WHEN MATCHED AND d.hash_diff <> s.hash_diff THEN
  UPDATE SET valid_to = s.updated_at, is_current = FALSE
WHEN NOT MATCHED THEN
  INSERT (customer_id, full_name, email, city, state, hash_diff, valid_from, valid_to, is_current)
  VALUES (s.customer_id, s.full_name, s.email, s.city, s.state, s.hash_diff, s.updated_at, '9999-12-31', TRUE);

SELECT customer_key, customer_id, full_name, city, valid_from, valid_to, is_current
FROM HICHAM_ERRIHANI_DB.MARTS.DIM_CUSTOMER
WHERE customer_id IN (SELECT customer_id FROM HICHAM_ERRIHANI_DB.MARTS.DIM_CUSTOMER GROUP BY customer_id HAVING COUNT(*) > 1)
ORDER BY customer_id, valid_from
LIMIT 10;

-- 9. Products are SCD Type 1: just overwrite the price
MERGE INTO HICHAM_ERRIHANI_DB.MARTS.DIM_PRODUCT d
USING HICHAM_ERRIHANI_DB.CLEAN.PRODUCTS p
ON d.product_id = p.product_id
WHEN MATCHED AND d.unit_price <> p.unit_price THEN
  UPDATE SET unit_price = p.unit_price
WHEN NOT MATCHED THEN
  INSERT VALUES (p.product_id, p.product_name, p.category, p.brand, p.unit_price);

-- 10. Rebuild the fact table and check both days
CREATE OR REPLACE TABLE HICHAM_ERRIHANI_DB.MARTS.FACT_SALES AS
SELECT i.order_item_id, i.order_id,
       TO_NUMBER(TO_CHAR(o.order_date, 'YYYYMMDD')) AS date_key,
       o.customer_id, i.product_id, o.order_ts, o.status, o.payment_method,
       i.quantity, i.unit_price, i.discount_pct, i.line_amount
FROM HICHAM_ERRIHANI_DB.CLEAN.ORDER_ITEMS i
JOIN HICHAM_ERRIHANI_DB.CLEAN.ORDERS o ON o.order_id = i.order_id;

SELECT d.full_date, COUNT(DISTINCT f.order_id) AS orders, SUM(f.line_amount) AS revenue
FROM HICHAM_ERRIHANI_DB.MARTS.FACT_SALES f
JOIN HICHAM_ERRIHANI_DB.MARTS.DIM_DATE d ON d.date_key = f.date_key
WHERE f.status <> 'CANCELLED'
GROUP BY d.full_date
ORDER BY d.full_date;
