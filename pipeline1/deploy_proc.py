"""
deploy_proc.py
transform_orders を Snowflake にストアドプロシージャとして登録する。
登録後は SQL から CALL ANALYTICS.TRANSFORM_ORDERS() で呼べる（Task が呼ぶ）。
"""

import pathlib
import tomllib

from snowflake.snowpark import Session
from transform_proc import transform_orders


def main():
    cfg_path = pathlib.Path.home() / ".snowflake" / "connections.toml"
    conn = tomllib.loads(cfg_path.read_text())["dev"]

    with Session.builder.configs(conn).create() as session:
        session.use_database("DEV_PIPELINE")
        session.use_schema("ANALYTICS")

        session.sproc.register(
            func=transform_orders,
            name="TRANSFORM_ORDERS",
            packages=["snowflake-snowpark-python"],
            is_permanent=True,
            stage_location="@RAW.ORDERS_STAGE",  # プロシージャ実体の置き場(検証用に流用)
            replace=True,
        )
        print("registered: ANALYTICS.TRANSFORM_ORDERS()")


if __name__ == "__main__":
    main()
