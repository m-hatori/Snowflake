-- ============================================================
-- 01_raw_tables.sql
-- 生データ着地テーブル
--   Snowpipe からの COPY を受ける。スキーマは緩め(VARIANT)にして
--   壊れた入力でも一旦取り込めるようにするのが定石。
-- ============================================================

USE DATABASE DEV_PIPELINE;
USE SCHEMA RAW;

CREATE TABLE IF NOT EXISTS ORDERS_RAW (
    RAW_PAYLOAD   VARIANT,                         -- JSON 本体をそのまま保持
    SOURCE_FILE   STRING,                          -- どのファイル由来か
    LOAD_TS       TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()  -- 取り込み時刻
);
