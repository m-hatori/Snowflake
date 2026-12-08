# Snowflake パイプライン雛形（Snowpipe → Stream → Task → Snowpark）

ステージに届いた注文データ（JSON）を取り込み、差分だけを変換して
分析用テーブルに反映する、Snowflake ネイティブな ELT パイプラインの最小構成です。

## 全体の流れ

```
[クラウドストレージ(S3等)]
        │  ファイル到着
        ▼
   Snowpipe  ──auto-ingest──▶  RAW.ORDERS_RAW (生データ着地)
                                      │
                                 Stream が差分(新着行)を追跡
                                      │
        Task が定期起動 ─── SYSTEM$STREAM_HAS_DATA() で差分有無を確認
                                      │ 差分あり
                                      ▼
                          Snowpark ストアドプロシージャ
                          (Python DataFrame で変換)
                                      │ MERGE
                                      ▼
                          ANALYTICS.ORDERS (整形済みテーブル)
```

- **Snowpipe + Stream + Task** … 取り込みと実行制御（骨格）
- **Snowpark** … 変換ロジックの中身（Python）

## ディレクトリ

```
snowflake-pipeline/
├── README.md
├── sql/
│   ├── 00_setup.sql          # WH / DB / SCHEMA / FILE FORMAT / STAGE
│   ├── 01_raw_tables.sql     # 生データ着地テーブル
│   ├── 02_snowpipe.sql       # Snowpipe (auto-ingest)
│   ├── 03_stream.sql         # 生テーブルに対する Stream
│   ├── 04_target_tables.sql  # 整形済みテーブル
│   └── 05_task.sql           # Snowpark プロシージャを呼ぶ Task
├── snowpark/
│   ├── transform_proc.py     # 変換ロジック（Snowpark）
│   ├── deploy_proc.py        # プロシージャを Snowflake に登録
│   └── requirements.txt
├── config/
│   └── connection.toml.example  # 接続情報のテンプレート（実体はコミットしない）
└── .gitignore
```

## セットアップ手順

前提: Snowflake CLI (`snow`) または `snowflake-connector-python` が利用可能なこと。
**必ず開発用の DB / WAREHOUSE で実行すること。**

1. 接続設定
   ```bash
   cp config/connection.toml.example ~/.snowflake/connections.toml
   # ~/.snowflake/connections.toml を編集（キーペア認証推奨）
   ```

2. オブジェクト作成（順番に実行）
   ```bash
   for f in sql/00_setup.sql sql/01_raw_tables.sql sql/03_stream.sql sql/04_target_tables.sql; do
     snow sql -f "$f"
   done
   ```

3. Snowpark プロシージャを登録
   ```bash
   pip install -r snowpark/requirements.txt
   python snowpark/deploy_proc.py
   ```

4. Snowpipe と Task を作成
   ```bash
   snow sql -f sql/02_snowpipe.sql
   snow sql -f sql/05_task.sql
   ```

5. 動作確認
   - 内部ステージにサンプル JSON を put → `RAW.ORDERS_RAW` に着地するか
   - `SELECT SYSTEM$STREAM_HAS_DATA('RAW.ORDERS_STREAM');` が TRUE になるか
   - Task を `EXECUTE TASK ANALYTICS.LOAD_ORDERS_TASK;` で手動起動 → `ANALYTICS.ORDERS` に反映されるか

## 注意（データエンジニア向け）

- 認証情報（connections.toml / 秘密鍵）は **絶対にコミットしない**（.gitignore 済み）。
- 本番ステージ・本番 WH には向けない。dev で検証してから昇格させる。
- Snowpipe の auto-ingest はクラウド側の通知連携（S3 のイベント通知等）が別途必要。
  検証だけなら `ALTER PIPE ... REFRESH` や手動 COPY でも代替できる。
- Task はサーバーレスか専用 WH かでコスト特性が変わる。最初は最小サイズで。
