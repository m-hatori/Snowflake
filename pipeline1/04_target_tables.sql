-- ============================================================
-- 04_target_tables.sql
-- 整形済み(分析用)テーブル。Snowpark プロシージャが MERGE で書き込む。
-- ============================================================

USE DATABASE DEV_PIPELINE;
USE SCHEMA ANALYTICS;

CREATE TABLE IF NOT EXISTS ORDERS (
    ORDER_ID      STRING        NOT NULL,
    CUSTOMER_ID   STRING,
    AMOUNT        NUMBER(12,2),
    CURRENCY      STRING,
    ORDER_TS      TIMESTAMP_NTZ,
    UPDATED_AT    TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP(),
    CONSTRAINT PK_ORDERS PRIMARY KEY (ORDER_ID)
);
