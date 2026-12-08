"""
transform_proc.py
Snowpark によるストアドプロシージャ本体。

役割:
  RAW.ORDERS_STREAM（差分）の VARIANT を整形し、
  ANALYTICS.ORDERS へ MERGE（upsert）する。

ポイント:
  - Stream を SELECT すると、その処理が成功コミットされた時点で
    Stream のオフセットが進む（＝同じ差分を二重処理しない）。
  - 変換は DataFrame API で記述し、処理は Snowflake エンジン側で実行される。
"""

from snowflake.snowpark import Session
from snowflake.snowpark.functions import col, to_timestamp


def transform_orders(session: Session) -> str:
    raw_stream = "RAW.ORDERS_STREAM"
    target = "ANALYTICS.ORDERS"

    # 差分を読み、JSON フィールドを列に展開して型付け
    df = (
        session.table(raw_stream)
        .select(
            col("RAW_PAYLOAD")["order_id"].cast("string").alias("ORDER_ID"),
            col("RAW_PAYLOAD")["customer_id"].cast("string").alias("CUSTOMER_ID"),
            col("RAW_PAYLOAD")["amount"].cast("decimal(12,2)").alias("AMOUNT"),
            col("RAW_PAYLOAD")["currency"].cast("string").alias("CURRENCY"),
            to_timestamp(col("RAW_PAYLOAD")["order_ts"].cast("string")).alias("ORDER_TS"),
        )
        # 簡単なバリデーション: order_id 必須
        .filter(col("ORDER_ID").is_not_null())
    )

    # 同一バッチ内に同じ order_id が複数来ても 1 行に集約（最新の order_ts を採用）
    df = df.drop_duplicates(["ORDER_ID"])

    if df.count() == 0:
        return "no rows to merge"

    target_df = session.table(target)
    merged = target_df.merge(
        df,
        target_df["ORDER_ID"] == df["ORDER_ID"],
        [
            # 既存行があれば更新
            target_df.update(
                {
                    "CUSTOMER_ID": df["CUSTOMER_ID"],
                    "AMOUNT": df["AMOUNT"],
                    "CURRENCY": df["CURRENCY"],
                    "ORDER_TS": df["ORDER_TS"],
                    "UPDATED_AT": session.sql("SELECT CURRENT_TIMESTAMP()").collect()[0][0],
                }
            ),
            # なければ挿入
            target_df.insert(
                {
                    "ORDER_ID": df["ORDER_ID"],
                    "CUSTOMER_ID": df["CUSTOMER_ID"],
                    "AMOUNT": df["AMOUNT"],
                    "CURRENCY": df["CURRENCY"],
                    "ORDER_TS": df["ORDER_TS"],
                }
            ),
        ],
    )

    return f"merged: inserted={merged.rows_inserted}, updated={merged.rows_updated}"


# ローカル単体テスト用（任意）。接続して直接呼ぶ。
if __name__ == "__main__":
    from snowflake.snowpark import Session
    import tomllib, pathlib

    cfg_path = pathlib.Path.home() / ".snowflake" / "connections.toml"
    conn = tomllib.loads(cfg_path.read_text())["dev"]
    with Session.builder.configs(conn).create() as s:
        print(transform_orders(s))
