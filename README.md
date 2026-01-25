# Kadou

リソース配置管理システム - チームメンバーのプロジェクトアサインと稼働管理を効率化するWebアプリケーション

## 機能

- **ユーザー管理**: 部署・チーム単位での組織管理、ロールベースのアクセス制御
- **プロジェクト管理**: プロジェクトの作成・編集、メンバーアサイン、工数管理
- **稼働管理**: 月次の稼働予定（Work Plan）と日次の稼働実績（Work Record）の記録
- **アサイン依頼**: プロジェクトへのメンバーアサイン依頼と承認ワークフロー
- **チャット**: アサイン依頼に関するコミュニケーション機能
- **Slack連携**: 通知機能（オプション）

## 技術スタック

- Ruby 3.4.7
- Rails 8.1.1
- PostgreSQL
- Hotwire (Turbo + Stimulus)
- Tailwind CSS

### 主要Gem

- Devise (認証)
- CanCanCan (認可)
- Pagy (ページネーション)
- Draper (デコレーター)
- pg_search (全文検索)

## セットアップ

### 必要条件

- Ruby 3.4.7
- PostgreSQL 14+
- Node.js (Tailwind CSS ビルド用)

### インストール

```bash
# リポジトリをクローン
git clone git@github.com:hirolibe/kadou.git
cd kadou

# 依存関係をインストール
bundle install

# データベースをセットアップ
bin/rails db:create db:migrate db:seed

# 開発サーバーを起動
bin/dev
```

http://localhost:3000 でアクセスできます。

## 開発

### テスト実行

```bash
bundle exec rspec
```

### コード品質チェック

```bash
# RuboCop (Linter)
bin/rubocop

# Brakeman (セキュリティスキャン)
bin/brakeman

# 依存関係の脆弱性チェック
bin/bundler-audit
```

## ディレクトリ構成

```
app/
├── controllers/     # コントローラー
├── models/          # モデル（User, Team, Project, WorkPlan 等）
├── views/           # ビューテンプレート
├── services/        # サービスクラス（SlackNotifier 等）
└── javascript/      # Stimulus コントローラー

config/
├── routes.rb        # ルーティング設定
└── database.yml     # データベース設定

db/
├── migrate/         # マイグレーションファイル
└── schema.rb        # スキーマ定義

spec/
├── models/          # モデルスペック
└── factories/       # FactoryBot ファクトリー
```

## ライセンス

このプロジェクトは [MIT License](LICENSE) の下で公開されています。
