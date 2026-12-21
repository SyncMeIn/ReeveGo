# Reeve-Go

**資格情報や安全上の制約を手放さずに、AI によるサーバー運用を安全に。**

Reeve-Go は、Claude Code、Cursor、Codex、Devin などの AI コーディングエージェント向けに設計された、**依存関係ゼロの単一バイナリ AI 運用コントロールプレーン兼 LAN 踏み台**です。AI クライアントと SSH サーバーの間に配置され、実サーバーの IP アドレス、パスワード、秘密鍵をモデルに見せません。高リスク操作には人による承認を求め、出力をマスキングし、操作を改ざん検知可能な暗号化監査チェーンに記録します。

![承認キュー](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq7hy3y.webp?2)

> このリポジトリは Reeve-Go の公式配布・ヘルプセンターです。クロスプラットフォームのビルド済みバイナリ（[Releases](https://github.com/SyncMeIn/ReeveGo/releases)）、インストールスクリプト、デプロイ用テンプレート、利用ドキュメントを提供します。

**言語:** [简体中文](README.md) | [English](README.en.md) | 日本語 | [Français](README.fr.md) | [Deutsch](README.de.md)

---

## Reeve-Go を選ぶ理由

| リスク | AI に SSH を直接渡す／保護されていない MCP | Reeve-Go コントロールプレーン |
| :--- | :--- | :--- |
| **サーバー資格情報** | パスワードや鍵がプロンプトやクライアント設定に露出 | AES-256-GCM 暗号化 Vault。**資格情報の平文はモデルに渡らない**。ホスト IP とユーザー名も隔離 |
| **危険なコマンド** | `rm -rf /` や `sudoers` の編集がそのまま実行される可能性 | **3 段階の危険度にまたがる 91 件の強制ブロック規則**、5 段階の AI ポリシー、資産グループのアームゲート |
| **人による確認** | スクロールするターミナルではコマンドの危険性を把握しにくい | 構文ハイライト付きネイティブ承認ダイアログ（`Esc` で拒否 / `Ctrl+Enter` で承認）または WeCom・Feishu・DingTalk のカード通知 |
| **root / sudo** | 制御を失ったり、パスワードを露出したりしやすい | 1 回限りの `DANGEROUS` sudo 承認と、`visudo` で検証する最小権限の `/etc/sudoers.d/` 管理 |
| **機密出力** | ログや設定内の秘密情報がモデルに返る可能性 | PEM 鍵、クラウドアクセスキー、JWT、DSN パスワード、トークン、Webhook シークレットを送信前にマスキング |
| **監査可能性** | テキストログは改変可能 | **HMAC-SHA256 改ざん検知監査チェーン**、フィルタリング、オフライン整合性検証、暗号化アーカイブ |
| **チーム運用** | 通常はローカルの単一ユーザーに限定 | 1 つのバイナリで**デスクトップモード**と**複数ユーザー LAN 踏み台**をサポート（RBAC、SoD 二者確認、TOTP） |

---

## 2 つの動作モード、1 つのバイナリ

### 1. デスクトップモード（個人開発者）
`reeve-go ui` を実行すると、システムトレイに常駐し、ローカル Web ワークスペース（青いアイコン）と最前面に表示されるネイティブ承認ダイアログを開きます。AI クライアントはマスターパスワードを渡さないブリッジ `reeve-go mcp` 経由で接続します。

[デスクトップクイックスタート](docs/ja/03-クイックスタート/03.1-デスクトップクイックスタート.md)を参照してください。

### 2. LAN 踏み台モード（運用・開発チーム）
Linux 上で `reeve-go server` を実行し、HTTPS マルチロールコンソール、標準 Streamable HTTP `/mcp` エンドポイント、資産グループ分離、SoD 二者確認、WeCom/Feishu/DingTalk 通知、プロセス内暗号化バックアップ復元を提供します。

[踏み台デプロイガイド](docs/ja/03-クイックスタート/03.2-LAN踏み台デプロイガイド.md)を参照してください。

---

## クイックインストール

### Linux / macOS
```bash
curl -fsSL https://raw.githubusercontent.com/SyncMeIn/ReeveGo/main/scripts/install.sh | sh
```

### Windows (PowerShell)
```powershell
irm https://raw.githubusercontent.com/SyncMeIn/ReeveGo/main/scripts/install.ps1 | iex
```

または [GitHub Releases](https://github.com/SyncMeIn/ReeveGo/releases/latest) から対応バイナリをダウンロードし、`sha256sums.txt` で検証してください。

```bash
sha256sum -c sha256sums.txt --ignore-missing
```

---

## 組み込み MCP 機能

| 用途 | 主なツール | 機能と安全策 |
| :--- | :--- | :--- |
| ホスト一覧と診断 | `list_servers`、`system_info`、`disk_usage`、`tail_log` | 呼び出し元に許可されたホストとシステム／ログ情報を取得。機密出力は制御・マスキング |
| SSH コマンド | `ssh_exec` | 実行ごとにポリシー、危険コマンド規則、承認、監査を適用 |
| 長時間ジョブ | `ssh_exec_async`、`ssh_job_list`、`ssh_job_poll`、`ssh_job_cancel` | ジョブの開始、状態・差分出力の取得、実行中ジョブのキャンセル |
| ファイル操作 | `sftp_read`、`sftp_write`、`sftp_upload`、`sftp_upload_prepare` | 読み書きと大容量アップロードを制御。内容を検証し、ワンタイムチケットで保護 |
| 監視と所見 | `get_host_monitor`、`list_ops_findings`、`get_ops_finding`、`triage_ops_finding` | ホスト指標や点検所見を取得。MCP による分析補助は可能だが、アラートを黙って閉じることはできない |
| ナレッジと自動化 | `recall_experience`、`evaluate_skills`、`runbook_dry_run`、`run_runbook` | 審査済みの経験・スキルを取得し、パラメータ化 Runbook をプレビュー／実行。実行はポリシー、承認、監査の対象 |

組み込み AI アシスタント、Web ターミナル、踏み台管理、Vault、バックアップ、計画中機能の状態を含む全機能は[02.3 製品機能一覧](docs/ja/02-プロジェクト設計/02.3-製品機能一覧.md)を参照してください。

---

## ドキュメント

- [ドキュメント構成と言語対応](docs/ja/ドキュメント構成と言語対応.md)
- **02 プロジェクト設計**
  - [02.1 リポジトリとドキュメント構成](docs/ja/02-プロジェクト設計/02.1-リポジトリとドキュメント構成.md)
  - [02.2 製品機能の関係](docs/ja/02-プロジェクト設計/02.2-製品機能の関係.md)
  - [02.3 製品機能一覧](docs/ja/02-プロジェクト設計/02.3-製品機能一覧.md)
- **03 クイックスタート**
  - [03.1 デスクトップクイックスタートと AI クライアント接続](docs/ja/03-クイックスタート/03.1-デスクトップクイックスタート.md)
  - [03.2 複数ユーザー LAN 踏み台のデプロイ](docs/ja/03-クイックスタート/03.2-LAN踏み台デプロイガイド.md)
- **04 運用**
  - [04.1 一時的な特権承認と sudo 管理](docs/ja/04-運用機能/04.1-一時特権承認とsudo管理.md)
  - [04.2 暗号化バックアップと復元](docs/ja/04-運用機能/04.2-暗号化バックアップと復元.md)
  - [04.3 サービス資格情報と SSH キー Vault（計画中）](docs/ja/04-運用機能/04.3-サービス資格情報とSSHキーボルトのロードマップ.md)
- **05 セキュリティ**
  - [05.1 セキュリティアーキテクチャ](docs/ja/05-セキュリティ/05.1-セキュリティアーキテクチャ.md)
  - [05.2 脆弱性報告とダウンロード検証](docs/ja/05-セキュリティ/05.2-脆弱性報告とダウンロード検証.md)
- **06 リファレンス**
  - [06.1 FAQ とトラブルシューティング](docs/ja/06-リファレンス/06.1-FAQとトラブルシューティング.md)

## スクリーンショット

![システム監視](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq7g6f8.webp)

![Web ターミナル](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq7timg.webp)

| ![](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq7vz56.webp) | ![](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq7xjzx.webp) | ![](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq7ydfr.webp) | ![](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq7z6nd.webp?2) |
| --- | --- | --- | --- |
| ![](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq815qr.webp?2) | ![](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq80mer.webp) | ![](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq81ubq.webp) | ![](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq82lj1.webp) |

![ナレッジベースと Runbook](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq7pr55.webp)

![監査ログ](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq7qpk7.webp)

![個人セキュリティ](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq7rma7.webp)

## 謝辞

[reeve ツール](https://reeve.ruoyi.plus/)の関連する考え方に着想を得ました。ここに感謝します。

## フィードバック

質問や機能要望は[Issue](https://github.com/SyncMeIn/ReeveGo/issues)へお寄せください。脆弱性は[セキュリティポリシー](docs/ja/05-セキュリティ/05.2-脆弱性報告とダウンロード検証.md)に従って非公開で報告してください。
