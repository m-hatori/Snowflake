-- ============================================================
-- 05_task.sql
-- Task: 定期起動し、Stream に差分があるときだけ Snowpark プロシージャを呼ぶ
--   ※ 先に snowpark/deploy_proc.py でプロシージャを登録しておくこと
-- ============================================================

USE DATABASE DEV_PIPELINE;
USE SCHEMA ANALYTICS;

CREATE OR REPLACE TASK LOAD_ORDERS_TASK
  WAREHOUSE = DEV_WH                       -- サーバーレスにする場合は WAREHOUSE 行を消す
  SCHEDULE = '5 MINUTE'                    -- 5分ごとにチェック
  WHEN SYSTEM$STREAM_HAS_DATA('DEV_PIPELINE.RAW.ORDERS_STREAM')  -- 差分があるときだけ実行
  AS
    CALL ANALYTICS.TRANSFORM_ORDERS();     -- Snowpark プロシージャ呼び出し

-- Task は作成直後は SUSPEND 状態。明示的に有効化が必要。
ALTER TASK LOAD_ORDERS_TASK RESUME;

-- 手動で1回だけ走らせて確認したいとき:
--   EXECUTE TASK LOAD_ORDERS_TASK;
-- 実行履歴の確認:
--   SELECT * FROM TABLE(INFORMATION_SCHEMA.TASK_HISTORY(
--     TASK_NAME => 'LOAD_ORDERS_TASK')) ORDER BY SCHEDULED_TIME DESC;
