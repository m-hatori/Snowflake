-- ============================================================
-- 03_stream.sql
-- Stream: ORDERS_RAW に追加された行(差分)を追跡する
--   APPEND_ONLY = TRUE …… 追記のみ追跡（Snowpipe ロードはこれで十分かつ低コスト）
-- ============================================================

USE DATABASE DEV_PIPELINE;
USE SCHEMA RAW;

CREATE OR REPLACE STREAM ORDERS_STREAM
  ON TABLE ORDERS_RAW
  APPEND_ONLY = TRUE;

-- 差分があるかの確認(Task のゲートにも使う):
--   SELECT SYSTEM$STREAM_HAS_DATA('RAW.ORDERS_STREAM');
