# Design Document

## Overview

Docker化されたRailsプロジェクトは、開発環境の一貫性を保ち、セットアップを簡素化するために、Docker ComposeとDockerfileを使用して構築されます。このアーキテクチャは、Webアプリケーションコンテナ、データベースコンテナ、および永続化ボリュームで構成されます。

## Architecture

### Container Architecture

```mermaid
graph TB
    subgraph "Docker Compose Environment"
        App[App Container<br/>Rails App]
        DB[Database Container<br/>MySQL]
        
        App -->|TCP Connection| DB
        
        subgraph "Volumes"
            AppCode[Source Code Volume]
            DBData[Database Data Volume]
            Gems[Bundle Cache Volume]
        end
        
        App -.->|Mount| AppCode
        App -.->|Mount| Gems
        DB -.->|Mount| DBData
    end
    
    Host[Host Machine] -->|Port 3000| App
    Host -.->|Code Changes| AppCode
```

### Technology Stack

- **Base Image**: ruby:3.4.7-bookworm-slim
- **Database**: MySQL 8.4.5
- **Web Server**: Puma (Rails標準)
- **Orchestration**: Docker Compose v2

## Components and Interfaces

### 1. Dockerfile

Railsアプリケーション用のDockerイメージを定義します。

**主要な構成要素:**

- **ベースイメージ**: ruby:3.4.7-bookworm-slim
- **システム依存関係**: Node.js、Yarn、MySQLクライアントライブラリ、build-essential
- **作業ディレクトリ**: `/app`
- **依存関係のインストール**: Gemfile/Gemfile.lockを先にコピーしてキャッシュを活用
- **アプリケーションコード**: 全ソースコードをコピー
- **エントリーポイント**: サーバー起動前の準備スクリプト

**レイヤー最適化戦略:**
```
1. システムパッケージのインストール（変更頻度: 低）
2. Gemfile/Gemfile.lockのコピー（変更頻度: 中）
3. bundle install（変更頻度: 中）
4. アプリケーションコードのコピー（変更頻度: 高）
```

### 2. compose.yaml

複数のコンテナとその関係を定義します。

**Services:**

#### app サービス
- **Build Context**: カレントディレクトリ
- **Image Name**: devise-omniauth-2025-app
- **Port Mapping**: 3000:3000
- **Volumes**:
  - `.:/app` - ソースコードのマウント
  - `bundle_cache:/usr/local/bundle` - Gemキャッシュ
- **Environment Variables**: 
  - DATABASE_URL
  - RAILS_ENV
  - TZ=Asia/Tokyo
- **Depends On**: db サービス
- **Command**: `bundle exec rails server -b 0.0.0.0`

#### db サービス
- **Image**: mysql:8.4.5
- **Volumes**: `mysql_data:/var/lib/mysql`
- **Environment Variables**: 
  - MYSQL_ROOT_PASSWORD
  - MYSQL_DATABASE
  - MYSQL_USER
  - MYSQL_PASSWORD
  - TZ=Asia/Tokyo
- **Port Mapping**: 3306:3306（オプション、デバッグ用）

**Named Volumes:**
- `mysql_data`: データベースデータの永続化
- `bundle_cache`: Gemの永続化

### 3. entrypoint.sh

コンテナ起動時の初期化スクリプト。

**責務:**
- 既存のserver.pidファイルの削除
- データベース接続の待機
- 必要に応じてデータベースの作成・マイグレーション

### 4. .env ファイル

環境変数の設定ファイル（.gitignoreに含める）。

**含まれる設定:**
- `MYSQL_ROOT_PASSWORD`
- `MYSQL_DATABASE`
- `MYSQL_USER`
- `MYSQL_PASSWORD`
- `DATABASE_URL`
- `RAILS_ENV`
- `TZ=Asia/Tokyo`

### 5. database.yml

Railsのデータベース設定ファイル。

**設計方針:**
- 環境変数からデータベース接続情報を読み込む
- Docker環境とローカル環境の両方をサポート
- `host: db`でDocker Composeのサービス名を使用
- MySQLアダプター（mysql2 gem）を使用

## Data Models

### Volume Management

**Source Code Volume:**
- Type: Bind Mount
- Host Path: `.`
- Container Path: `/app`
- Purpose: ホットリロードのためのコード同期

**Bundle Cache Volume:**
- Type: Named Volume
- Name: `bundle_cache`
- Container Path: `/usr/local/bundle`
- Purpose: Gemの再インストール回避

**Database Volume:**
- Type: Named Volume
- Name: `mysql_data`
- Container Path: `/var/lib/mysql`
- Purpose: データベースデータの永続化

### Network Configuration

Docker Composeは自動的にブリッジネットワークを作成し、サービス名でDNS解決を提供します。

- App Container → Database Container: `db:3306`
- Host → App Container: `localhost:3000`

## Error Handling

### Container Startup Failures

**データベース接続エラー:**
- entrypoint.shでリトライロジックを実装
- `wait-for-it.sh`または同等のスクリプトを使用
- タイムアウト: 30秒

**Port Already in Use:**
- エラーメッセージで既存プロセスの停止を案内
- compose.yamlでポート番号を環境変数化してカスタマイズ可能に

**Volume Permission Issues:**
- Dockerfileでユーザー権限を適切に設定
- 必要に応じて`chown`コマンドを使用

### Development Workflow Errors

**Gemfile変更後のエラー:**
- `docker compose build`でイメージを再ビルド
- または`docker compose run app bundle install`で依存関係を更新

**Database Migration Errors:**
- `docker compose run app rails db:reset`でデータベースをリセット
- ログを確認して具体的なエラーを特定

## Testing Strategy

### Local Testing

開発者は以下のコマンドでローカル環境をテストできます：

```bash
# コンテナのビルドと起動（バックグラウンド）
docker compose up -d --build

# データベースのセットアップ
docker compose run app rails db:create db:migrate

# テストの実行
docker compose run app rails test

# コンテナ内でのインタラクティブな作業
docker compose run app bash
docker compose run app rails console
```

### Validation Checklist

1. **コンテナ起動**: `docker compose up -d`が正常に完了する
2. **アプリケーションアクセス**: `http://localhost:3000`でRailsのウェルカムページが表示される
3. **データベース接続**: Railsコンソールでデータベースクエリが実行できる
4. **ホットリロード**: コード変更がブラウザリフレッシュで反映される
5. **データ永続化**: コンテナ再起動後もデータベースデータが保持される
6. **タイムゾーン**: Railsアプリケーションとデータベースが`Asia/Tokyo`タイムゾーンで動作する

### Performance Considerations

- **ビルド時間**: マルチステージビルドは不要（開発環境のため）
- **起動時間**: データベース接続待機により初回起動は10-15秒程度
- **ファイル同期**: macOS/Windowsではボリュームマウントのパフォーマンスに注意
  - 必要に応じて`:cached`または`:delegated`オプションを使用

## Implementation Notes

### Dockerfile Best Practices

1. `.dockerignore`ファイルを作成して不要なファイルを除外
2. Gemfileの変更を検出してキャッシュを活用
3. 開発用と本番用で異なるDockerfileを使用する場合は`Dockerfile.dev`を作成

### Security Considerations

1. `.env`ファイルを`.gitignore`に追加
2. `.env.example`を提供してテンプレートを共有
3. 本番環境では異なる認証情報を使用
4. データベースポートは外部に公開しない（開発時のみオプション）

### Documentation Requirements

プロジェクトのREADMEに以下を含める：

1. 前提条件（Docker、Docker Composeのインストール）
2. セットアップ手順
3. よく使うコマンド
4. トラブルシューティングガイド
