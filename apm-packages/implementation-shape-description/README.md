# 実装構造の説明

PRで何を作り、なぜその機構を導入したのかを、人間が一つずつ検討するための読み取り専用Skillです。必要性の判定や修正は行いません。

## 導入

配布元のチェックアウトやプロジェクトごとの導入は不要です。任意のディレクトリからユーザー単位で導入します。

```sh
apm install suusanex/coding_agent_plan_and_verify_process/apm-packages/implementation-shape-description --global --target copilot,codex,agent-skills
```

更新・削除は[共通運用手順](../../docs/installation-and-maintenance.md#global-lifecycle)を参照してください。

## 使い方

GitHubの対象PRとコードを読める環境で、新規スレッドに次のように入力します。URLは対象PRに置き換えてください。

```text
$implementation-shape-description https://github.com/owner/repo/pull/123
```

実装概要、内部機構を含む機能一覧と導入理由、機能間の依存構造、代表的な実行シーケンスを会話内に返します。実装時の会話や設計資料がなくても利用でき、理由は出典のあるもの、推定、不明を区別します。
