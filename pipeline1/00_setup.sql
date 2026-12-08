-- ============================================================
-- 00_setup.sql
-- 基盤オブジェクト: Warehouse / Database / Schema / File Format / Stage
-- ※ 開発用の名前にしてあります。本番には流用しないこと。
-- ============================================================

-- 開発用ウェアハウス（最小サイズ・自動サスペンドでコスト抑制）
CREATE WAREHOUSE IF NOT EXISTS DEV_WH
  WAREHOUSE_SIZE = 'XSMALL'
  AUTO_SUSPEND = 60
  AUTO_RESUME = TRUE
  INITIALLY_SUSPENDED = TRUE;

CREATE DATABASE IF NOT EXISTS DEV_PIPELINE;

USE DATABASE DEV_PIPELINE;

-- 生データ着地用と分析用でスキーマを分ける
CREATE SCHEMA IF NOT EXISTS RAW;
CREATE SCHEMA IF NOT EXISTS ANALYTICS;

USE WAREHOUSE DEV_WH;

-- ------------------------------------------------------------
-- ファイルフォーマット: 1行1JSONオブジェクトの NDJSON を想定
-- ------------------------------------------------------------
CREATE OR REPLACE FILE FORMAT RAW.ORDERS_JSON_FF
  TYPE = JSON
  STRIP_OUTER_ARRAY = FALSE;

-- ------------------------------------------------------------
-- ステージ
--   検証用: 内部ステージ（PUT でローカルから投入できる）
--   本番用: 外部ステージ(S3等)の例も下にコメントで併記
-- ------------------------------------------------------------
CREATE STAGE IF NOT EXISTS RAW.ORDERS_STAGE
  FILE_FORMAT = RAW.ORDERS_JSON_FF;

-- 外部ステージ(S3)の例 ----------------------------------------
-- CREATE STORAGE INTEGRATION ... (事前に IAM ロール連携が必要)
-- CREATE STAGE RAW.ORDERS_STAGE
--   URL = 's3://your-bucket/orders/'
--   STORAGE_INTEGRATION = YOUR_S3_INTEGRATION
--   FILE_FORMAT = RAW.ORDERS_JSON_FF;
-- ------------------------------------------------------------
