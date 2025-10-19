# Docker化されたRailsプロジェクト

このプロジェクトは、Docker ComposeとDockerを使用してRails開発環境を構築します。一貫した開発環境を提供し、セットアップを簡素化します。

## 前提条件

このプロジェクトを実行するには、以下のソフトウェアがインストールされている必要があります：

- **Docker**: バージョン20.10以上
  - [Docker公式サイト](https://docs.docker.com/get-docker/)からインストール
- **Docker Compose**: バージョン2.0以上
  - Docker Desktopに含まれています（macOS/Windows）
  - Linuxの場合は[こちら](https://docs.docker.com/compose/install/)を参照

インストールの確認：
```bash
docker --version
docker compose version
```

## セットアップ手順

### 1. 環境変数の設定

`.env.example`をコピーして`.env`ファイルを作成します：

```bash
cp .env.example .env
```

必要に応じて`.env`ファイルの値を編集してください。

### 2. コンテナのビルドと起動

初回起動時は`--build`フラグを使用してイメージをビルドします：

```bash
docker compose up -d --build
```

- `-d`: バックグラウンドで実行
- `--build`: Dockerイメージを再ビルド

### 3. データベースのセットアップ

データベースを作成してマイグレーションを実行します：

```bash
docker compose run app rails db:create
docker compose run app rails db:migrate
```

### 4. アプリケーションへのアクセス

ブラウザで以下のURLにアクセスします：

```
http://localhost:3000
```

Railsのウェルカムページが表示されれば成功です。

## よく使うコマンド

### コンテナの操作

```bash
# コンテナの起動
docker compose up -d

# コンテナの停止
docker compose down

# コンテナの再起動
docker compose restart

# コンテナの状態確認
docker compose ps

# ログの確認
docker compose logs -f app
```

### Railsコマンド

```bash
# Railsコンソールの起動
docker compose run app rails console

# テストの実行
docker compose run app rails test

# マイグレーションの実行
docker compose run app rails db:migrate

# マイグレーションのロールバック
docker compose run app rails db:rollback

# データベースのリセット
docker compose run app rails db:reset

# ルーティングの確認
docker compose run app rails routes
```

### Bundlerコマンド

```bash
# Gemのインストール
docker compose run app bundle install

# Gemの更新
docker compose run app bundle update
```

### コンテナ内でのシェル操作

```bash
# Bashシェルの起動
docker compose run app bash

# または実行中のコンテナに接続
docker compose exec app bash
```

### データベース操作

```bash
# MySQLクライアントに接続
docker compose exec db mysql -u root -p

# データベースのバックアップ
docker compose exec db mysqldump -u root -p devise_omniauth_2025_development > backup.sql

# データベースのリストア
docker compose exec -T db mysql -u root -p devise_omniauth_2025_development < backup.sql
```

## 開発ワークフロー

### コードの変更

ホストマシンのソースコードを編集すると、コンテナ内に自動的に反映されます。ブラウザをリフレッシュして変更を確認してください。

### Gemfileの変更

Gemfileを変更した場合は、以下のコマンドを実行します：

```bash
# 依存関係のインストール
docker compose run app bundle install

# イメージの再ビルド（推奨）
docker compose up -d --build
```

### データベーススキーマの変更

マイグレーションファイルを作成・編集した後：

```bash
docker compose run app rails db:migrate
```

## トラブルシューティング

### ポートが既に使用されている

**エラー**: `Bind for 0.0.0.0:3000 failed: port is already allocated`

**解決方法**:
```bash
# 既存のプロセスを確認
lsof -i :3000

# プロセスを停止
kill -9 <PID>

# または、compose.yamlのポート番号を変更
# ports:
#   - "3001:3000"
```

### データベース接続エラー

**エラー**: `Can't connect to MySQL server`

**解決方法**:
```bash
# データベースコンテナの状態を確認
docker compose ps

# データベースコンテナのログを確認
docker compose logs db

# データベースコンテナを再起動
docker compose restart db

# 接続を待ってから再試行
sleep 10
docker compose run app rails db:migrate
```

### server.pidエラー

**エラー**: `A server is already running`

**解決方法**:
```bash
# コンテナを停止
docker compose down

# 再起動（entrypoint.shが自動的にserver.pidを削除）
docker compose up -d
```

### Gemのインストールエラー

**エラー**: `Could not find gem`

**解決方法**:
```bash
# Bundlerキャッシュをクリア
docker compose down
docker volume rm dockerized-rails-project_bundle_cache

# イメージを再ビルド
docker compose up -d --build

# 依存関係を再インストール
docker compose run app bundle install
```

### ボリュームの権限エラー

**エラー**: `Permission denied`

**解決方法**:
```bash
# コンテナ内で権限を修正
docker compose run app bash
chown -R $(whoami):$(whoami) /app

# または、ボリュームを削除して再作成
docker compose down -v
docker compose up -d --build
```

### データベースデータのリセット

開発中にデータベースをクリーンな状態に戻したい場合：

```bash
# データベースを削除して再作成
docker compose run app rails db:drop db:create db:migrate

# またはシードデータを含めてリセット
docker compose run app rails db:reset
```

### コンテナの完全なクリーンアップ

すべてをリセットして最初からやり直す場合：

```bash
# コンテナとボリュームを削除
docker compose down -v

# イメージを削除（オプション）
docker rmi devise-omniauth-2025-app

# 再ビルドと起動
docker compose up -d --build
docker compose run app rails db:create db:migrate
```

## プロジェクト構成

```
.
├── Dockerfile              # Railsアプリケーション用のDockerイメージ定義
├── compose.yaml            # Docker Composeの設定
├── entrypoint.sh           # コンテナ起動時の初期化スクリプト
├── .env                    # 環境変数（gitignore対象）
├── .env.example            # 環境変数のテンプレート
├── .dockerignore           # Dockerビルド時に除外するファイル
└── README.md               # このファイル
```

## 環境変数

`.env`ファイルで以下の環境変数を設定できます：

- `MYSQL_ROOT_PASSWORD`: MySQLのrootパスワード
- `MYSQL_DATABASE`: データベース名
- `MYSQL_USER`: MySQLユーザー名
- `MYSQL_PASSWORD`: MySQLパスワード
- `DATABASE_URL`: Rails用のデータベース接続URL
- `RAILS_ENV`: Rails環境（development/test/production）
- `TZ`: タイムゾーン（デフォルト: Asia/Tokyo）

## 本番環境への展開

このDocker設定は開発環境用に最適化されています。本番環境では以下の変更を検討してください：

- マルチステージビルドの使用
- 本番用のWebサーバー（Nginx + Puma）の設定
- 環境変数の安全な管理（AWS Secrets Manager等）
- ボリュームマウントの代わりにイメージにコードを含める
- セキュリティ強化（非rootユーザーの使用等）

## サポート

問題が発生した場合は、以下を確認してください：

1. Dockerとdocker composeが最新バージョンか
2. `.env`ファイルが正しく設定されているか
3. ポート3000と3306が他のプロセスで使用されていないか
4. ログを確認（`docker compose logs -f`）

それでも解決しない場合は、Issueを作成してください。
