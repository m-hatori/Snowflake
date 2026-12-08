-- ============================================================
-- 02_snowpipe.sql
-- Snowpipe: ステージにファイルが届いたら ORDERS_RAW へ自動ロード
-- ============================================================

USE DATABASE DEV_PIPELINE;
USE SCHEMA RAW;

CREATE OR REPLACE PIPE ORDERS_PIPE
  AUTO_INGEST = TRUE          -- クラウド通知連携が前提。検証だけなら FALSE + 手動 REFRESH でも可
  AS
  COPY INTO ORDERS_RAW (RAW_PAYLOAD, SOURCE_FILE)
  FROM (
    SELECT
        $1,                         -- JSON オブジェクト全体
        METADATA$FILENAME           -- 由来ファイル名
    FROM @ORDERS_STAGE
  )
  FILE_FORMAT = (FORMAT_NAME = ORDERS_JSON_FF)
  ON_ERROR = CONTINUE;            -- 壊れた行はスキップして取り込みを止めない

-- auto-ingest 用の通知チャネル(ARN/URL)を確認したい場合:
--   SHOW PIPES;  または  SELECT SYSTEM$PIPE_STATUS('ORDERS_PIPE');
-- 検証で手動ロードする場合:
--   ALTER PIPE ORDERS_PIPE REFRESH;
