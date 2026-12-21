-- Chapter 7: Slowly changing dimensions
-- Keep every version of a customer with SCD type 2

USE ROLE ACCOUNTADMIN;
USE WAREHOUSE HICHAM_ERRIHANI_WH;
USE SCHEMA HICHAM_ERRIHANI_DB.MARTS;

-- 1. The dimension keeps history: valid_from, valid_to, is_current
CREATE OR REPLACE TABLE DIM_CUSTOMER (
  customer_key NUMBER AUTOINCREMENT START 1 INCREMENT 1 ORDER,
  customer_id NUMBER, full_name STRING, email STRING, city STRING, state STRING,
  hash_diff NUMBER, valid_from TIMESTAMP_NTZ, valid_to TIMESTAMP_NTZ, is_current BOOLEAN);

USE ROLE ACCOUNTADMIN;
GRANT CREATE VIEW ON SCHEMA HICHAM_ERRIHANI_DB.MARTS TO ROLE ACCOUNTADMIN;

GRANT ALL PRIVILEGES ON SCHEMA HICHAM_ERRIHANI_DB.MARTS TO ROLE ACCOUNTADMIN;

CREATE OR REPLACE VIEW HICHAM_ERRIHANI_DB.MARTS.STG_CUSTOMER AS
SELECT customer_id, full_name, email, city, state,
       HASH(full_name, email, city, state) AS hash_diff, updated_at
FROM HICHAM_ERRIHANI_DB.CLEAN.CUSTOMERS;

SELECT * FROM HICHAM_ERRIHANI_DB.MARTS.STG_CUSTOMER LIMIT 5;

-- 3. The SCD2 MERGE: expire the old version, insert the new one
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

SELECT COUNT(*) AS total_rows,
       COUNT_IF(is_current) AS current_rows,
       COUNT(DISTINCT customer_id) AS unique_customers
FROM HICHAM_ERRIHANI_DB.MARTS.DIM_CUSTOMER;

USE ROLE ACCOUNTADMIN;
USE WAREHOUSE HICHAM_ERRIHANI_WH;
USE SCHEMA HICHAM_ERRIHANI_DB.MARTS;

CREATE OR REPLACE TABLE DIM_CUSTOMER (
  customer_key NUMBER AUTOINCREMENT START 1 INCREMENT 1 ORDER,
  customer_id NUMBER, full_name STRING, email STRING, city STRING, state STRING,
  hash_diff NUMBER, valid_from TIMESTAMP_NTZ, valid_to TIMESTAMP_NTZ, is_current BOOLEAN);

GRANT CREATE VIEW ON SCHEMA HICHAM_ERRIHANI_DB.MARTS TO ROLE ACCOUNTADMIN;
GRANT ALL PRIVILEGES ON SCHEMA HICHAM_ERRIHANI_DB.MARTS TO ROLE ACCOUNTADMIN;

CREATE OR REPLACE VIEW HICHAM_ERRIHANI_DB.MARTS.STG_CUSTOMER AS
SELECT customer_id, full_name, email, city, state,
       HASH(full_name, email, city, state) AS hash_diff, updated_at
FROM HICHAM_ERRIHANI_DB.CLEAN.CUSTOMERS;

SELECT * FROM HICHAM_ERRIHANI_DB.MARTS.STG_CUSTOMER LIMIT 5;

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

SELECT COUNT(*) AS total_rows,
       COUNT_IF(is_current) AS current_rows,
       COUNT(DISTINCT customer_id) AS unique_customers
FROM HICHAM_ERRIHANI_DB.MARTS.DIM_CUSTOMER;

SELECT customer_id, full_name, city, updated_at
FROM HICHAM_ERRIHANI_DB.CLEAN.CUSTOMERS
LIMIT 5;

UPDATE HICHAM_ERRIHANI_DB.CLEAN.CUSTOMERS
SET city = 'Casablanca',
    updated_at = CURRENT_TIMESTAMP()
WHERE customer_id = 1;

SELECT customer_id, full_name, city, state, updated_at
FROM HICHAM_ERRIHANI_DB.CLEAN.CUSTOMERS
LIMIT 5;

UPDATE HICHAM_ERRIHANI_DB.CLEAN.CUSTOMERS
SET city = 'Casablanca',
    updated_at = CURRENT_TIMESTAMP()
WHERE customer_id = VOTRE_ID;

SELECT customer_id, full_name, city
FROM HICHAM_ERRIHANI_DB.CLEAN.CUSTOMERS
LIMIT 5;

UPDATE HICHAM_ERRIHANI_DB.CLEAN.CUSTOMERS
SET city = 'Casablanca',
    updated_at = CURRENT_TIMESTAMP()
WHERE customer_id = 1017;

SELECT customer_id, city, hash_diff, valid_from, valid_to, is_current
FROM HICHAM_ERRIHANI_DB.MARTS.DIM_CUSTOMER
WHERE customer_id = 1017
ORDER BY valid_from;

UPDATE HICHAM_ERRIHANI_DB.CLEAN.CUSTOMERS
SET city = 'Casablanca',
    updated_at = CURRENT_TIMESTAMP()
WHERE customer_id = 1017;

SELECT customer_id, city, hash_diff, valid_from, valid_to, is_current
FROM HICHAM_ERRIHANI_DB.MARTS.DIM_CUSTOMER
WHERE customer_id = 1017
ORDER BY valid_from;
SELECT COUNT(*) AS total_rows,
       COUNT_IF(is_current) AS current_rows,
       COUNT(DISTINCT customer_id) AS unique_customers
FROM HICHAM_ERRIHANI_DB.MARTS.DIM_CUSTOMER;

UPDATE HICHAM_ERRIHANI_DB.CLEAN.CUSTOMERS
SET city = 'Casablanca',
    updated_at = CURRENT_TIMESTAMP()
WHERE customer_id = 1017;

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

SELECT customer_id, city, hash_diff, valid_from, valid_to, is_current
FROM HICHAM_ERRIHANI_DB.MARTS.DIM_CUSTOMER
WHERE customer_id = 1017
ORDER BY valid_from;

SELECT COUNT(*) AS total_rows,
       COUNT_IF(is_current) AS current_rows,
       COUNT(DISTINCT customer_id) AS unique_customers
FROM HICHAM_ERRIHANI_DB.MARTS.DIM_CUSTOMER;

-- 6. Point-in-time join: the city at the time of each order
SELECT f.order_id, f.order_ts, c.city AS city_at_order_time, SUM(f.line_amount) AS order_amount
FROM HICHAM_ERRIHANI_DB.MARTS.FACT_SALES f
JOIN HICHAM_ERRIHANI_DB.MARTS.DIM_CUSTOMER c
  ON c.customer_id = f.customer_id
  AND f.order_ts >= c.valid_from AND f.order_ts < c.valid_to
WHERE f.customer_id = 1007
GROUP BY f.order_id, f.order_ts, c.city
ORDER BY f.order_ts;

