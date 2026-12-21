-- Chapter 5: The clean layer
-- Deduplicate and enrich the raw tables

USE ROLE DE_ROLE;
USE WAREHOUSE HICHAM_ERRIHANI_WH;
USE SCHEMA HICHAM_ERRIHANI_DB.CLEAN;

-- 1. Does raw have duplicates?
SELECT COUNT(*) AS total_rows, COUNT(DISTINCT order_id) AS unique_orders
FROM HICHAM_ERRIHANI_DB.RAW.ORDERS;

-- 2. Look at the duplicated orders
SELECT *
FROM HICHAM_ERRIHANI_DB.RAW.ORDERS
QUALIFY COUNT(*) OVER (PARTITION BY order_id) > 1
ORDER BY order_id
LIMIT 6;

USE ROLE ACCOUNTADMIN;
GRANT CREATE TABLE ON SCHEMA HICHAM_ERRIHANI_DB.CLEAN TO ROLE ACCOUNTADMIN;

SELECT CURRENT_ROLE();

CREATE OR REPLACE TABLE HICHAM_ERRIHANI_DB.CLEAN.ORDERS AS
SELECT order_id, customer_id, order_ts, order_ts::DATE AS order_date,
       status, payment_method, shipping_city, updated_at
FROM HICHAM_ERRIHANI_DB.RAW.ORDERS
QUALIFY ROW_NUMBER() OVER (PARTITION BY order_id ORDER BY updated_at DESC) = 1;

SELECT COUNT(*) AS total_rows, COUNT(DISTINCT order_id) AS unique_orders
FROM HICHAM_ERRIHANI_DB.CLEAN.ORDERS;
-- 5. Customers, with a full name and email domain
CREATE OR REPLACE TABLE HICHAM_ERRIHANI_DB.CLEAN.CUSTOMERS AS
SELECT customer_id, first_name, last_name,
       first_name || ' ' || last_name AS full_name,
       LOWER(email) AS email, SPLIT_PART(email, '@', 2) AS email_domain,
       phone, city, state, signup_date, updated_at
FROM HICHAM_ERRIHANI_DB.RAW.CUSTOMERS
QUALIFY ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY updated_at DESC) = 1;

-- 4. Order items, with the line amount after discount
CREATE OR REPLACE TABLE HICHAM_ERRIHANI_DB.CLEAN.ORDER_ITEMS AS
SELECT order_item_id, order_id, product_id, quantity, unit_price, discount_pct,
       ROUND(quantity * unit_price * (1 - discount_pct / 100), 2) AS line_amount
FROM HICHAM_ERRIHANI_DB.RAW.ORDER_ITEMS
QUALIFY ROW_NUMBER() OVER (PARTITION BY order_item_id ORDER BY order_item_id) = 1;

SELECT * FROM HICHAM_ERRIHANI_DB.CLEAN.ORDER_ITEMS LIMIT 10;

-- 5. Customers, with a full name and email domain
CREATE OR REPLACE TABLE HICHAM_ERRIHANI_DB.CLEAN.CUSTOMERS AS
SELECT customer_id, first_name, last_name,
       first_name || ' ' || last_name AS full_name,
       LOWER(email) AS email, SPLIT_PART(email, '@', 2) AS email_domain,
       phone, city, state, signup_date, updated_at
FROM HICHAM_ERRIHANI_DB.RAW.CUSTOMERS
QUALIFY ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY updated_at DESC) = 1;

-- Aperçu
SELECT * FROM HICHAM_ERRIHANI_DB.CLEAN.CUSTOMERS LIMIT 10;

-- 6. Products
CREATE OR REPLACE TABLE HICHAM_ERRIHANI_DB.CLEAN.PRODUCTS AS
SELECT product_id, product_name, category, brand, unit_price, updated_at
FROM HICHAM_ERRIHANI_DB.RAW.PRODUCTS
QUALIFY ROW_NUMBER() OVER (PARTITION BY product_id ORDER BY updated_at DESC) = 1;

-- 7. Raw vs clean
SELECT 'ORDERS' AS table_name,
       (SELECT COUNT(*) FROM HICHAM_ERRIHANI_DB.RAW.ORDERS) AS raw_rows,
       (SELECT COUNT(*) FROM HICHAM_ERRIHANI_DB.CLEAN.ORDERS) AS clean_rows UNION ALL
SELECT 'ORDER_ITEMS', (SELECT COUNT(*) FROM HICHAM_ERRIHANI_DB.RAW.ORDER_ITEMS), (SELECT COUNT(*) FROM HICHAM_ERRIHANI_DB.CLEAN.ORDER_ITEMS) UNION ALL
SELECT 'CUSTOMERS', (SELECT COUNT(*) FROM HICHAM_ERRIHANI_DB.RAW.CUSTOMERS), (SELECT COUNT(*) FROM HICHAM_ERRIHANI_DB.CLEAN.CUSTOMERS) UNION ALL
SELECT 'PRODUCTS', (SELECT COUNT(*) FROM HICHAM_ERRIHANI_DB.RAW.PRODUCTS), (SELECT COUNT(*) FROM HICHAM_ERRIHANI_DB.CLEAN.PRODUCTS);
