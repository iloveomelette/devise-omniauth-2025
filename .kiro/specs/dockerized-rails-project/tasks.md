# Implementation Plan

- [x] 1. Dockerfileの作成
  - ruby:3.4.7-bookworm-slimをベースイメージとして使用
  - システム依存関係（build-essential、default-libmysqlclient-dev、Node.js、Yarn）をインストール
  - 作業ディレクトリを/appに設定
  - Gemfile/Gemfile.lockを先にコピーしてbundle installを実行（レイヤーキャッシュ活用）
  - アプリケーションコード全体をコピー
  - entrypoint.shをエントリーポイントとして設定
  - _Requirements: 1.2, 4.1, 4.2_

- [x] 2. compose.yamlの作成
  - appサービスを定義（イメージ名: devise-omniauth-2025-app）
  - dbサービスを定義（MySQL 8.4.5）
  - ポートマッピング（app: 3000:3000、db: 3306:3306）
  - ボリューム設定（ソースコードマウント、bundle_cache、mysql_data）
  - 環境変数の設定（DATABASE_URL、RAILS_ENV、TZ=Asia/Tokyo）
  - サービス間の依存関係を設定（appがdbに依存）
  - _Requirements: 1.1, 1.3, 2.1, 2.2, 2.4, 3.3, 4.3_

- [x] 3. entrypoint.shスクリプトの作成
  - 既存のserver.pidファイルを削除するロジックを実装
  - データベース接続を待機するロジックを実装（タイムアウト30秒）
  - スクリプトに実行権限を付与
  - _Requirements: 2.3_

- [x] 4. 環境変数ファイルの作成
  - .envファイルを作成（MYSQL_ROOT_PASSWORD、MYSQL_DATABASE、MYSQL_USER、MYSQL_PASSWORD、DATABASE_URL、RAILS_ENV、TZ）
  - .env.exampleファイルを作成（テンプレートとして）
  - .gitignoreに.envを追加
  - _Requirements: 6.1, 6.3_

- [x] 5. database.ymlの設定
  - 環境変数からデータベース接続情報を読み込むように設定
  - MySQLアダプター（mysql2）を使用
  - development、test、production環境の設定を記述
  - _Requirements: 2.3, 6.2_

- [x] 6. .dockerignoreファイルの作成
  - 不要なファイル（.git、log、tmp、node_modules等）を除外
  - ビルド時間を短縮するための設定
  - _Requirements: 4.2_

- [x] 7. READMEドキュメントの作成
  - 前提条件（Docker、Docker Composeのインストール）を記載
  - セットアップ手順を記載（docker compose up -d --build、db:create、db:migrate）
  - よく使うコマンドを記載（rails console、rails test、bash等）
  - トラブルシューティングガイドを記載
  - _Requirements: 5.1, 5.2, 5.3, 5.4_

- [x] 8. Railsプロジェクトの初期化
  - rails newコマンドでプロジェクトを作成（--database=mysql、--skip-bundle、--minimal）
  - Gemfileにmysql2 gemが含まれていることを確認
  - 必要に応じてGemfileを調整
  - _Requirements: 1.2, 2.1_

- [x] 9. 統合テストと検証
  - docker compose up -dでコンテナをビルド・起動
  - docker compose run --rm app rails db:create db:migrateでデータベースをセットアップ
  - http://localhost:3000でRailsのウェルカムページにアクセス
  - ソースコードを変更してホットリロードを確認
  - docker compose run --rm app rails consoleでデータベース接続を確認
  - コンテナを再起動してデータ永続化を確認
  - タイムゾーン設定を確認（Time.zone、データベースのタイムゾーン）
  - _Requirements: 1.1, 1.3, 1.4, 2.3, 3.1, 3.2, 5.2_
