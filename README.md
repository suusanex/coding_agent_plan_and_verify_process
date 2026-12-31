# coding_agent_plan_and_verify_process

GitHub Copilot / CodexでPlan-first開発を行うためのAPM processes、agents、補助packageと、Codexの完了通知を扱うlocal toolsを管理するrepositoryです。

このREADMEは、利用目的から必要な構成を選び、そのまま導入を始めるためのQuickstartです。package固有のcollision、update、remove、詳細flowはリンク先を正本とします。

## このrepositoryでできること

- 既存Planから、model roleを分けて実装を進める。
- 実装前に既存codeに基づく判断資料を読み、論点ごとに質問・確定・スキップする。
- Ready PRを独立reviewし、修正と目的照合まで進める。
- bounded Planから実装、検証、残件判断までのcoverageを維持する。
- Goal Context・Solution Shape作成や、Codex完了eventの保存・閲覧を補助する。

対象の6つの開発プロセス用APM packageは、OSユーザー単位の`--global`導入だけを正式にサポートします。複数のwork repositoryから共通利用でき、repositoryごとの追加installは不要です。Notification RuntimeとCodex Local Inboxは独立したlocal toolsです。

## Quickstart: 目的から選ぶ

以下の対象process packageは任意のdirectoryから`--global`で導入します。更新・削除・旧local配置からの切替は[共通運用手順](docs/installation-and-maintenance.md#global-lifecycle)を参照してください。

global配布の検証版はAPM v0.26.0です。この版では標準のユーザーホーム配下にあるCodex / Copilotのagent配置を利用します。非標準のruntime homeと後続APM版の対応状況は共通運用手順を参照してください。

### 実装を改善したい

[Adaptive Implementation Execution](apm-packages/adaptive-implementation-execution/README.md)は、既にPlanやimplementation intentがある状態から、現在の親が構造コードとproduction buildを担当し、人への提示で停止します。実際の構造承認後に子が詳細実装・テスト・検証を完成します。

```powershell
apm install suusanex/coding_agent_plan_and_verify_process/apm-packages/adaptive-implementation-execution --target copilot,codex,agent-skills --global
$apmUserHome = if ($env:OS -eq 'Windows_NT') { $env:USERPROFILE } else { $env:HOME }
$apmHome = Join-Path $apmUserHome '.apm'
$moduleRoot = Join-Path $apmHome 'apm_modules/suusanex/coding_agent_plan_and_verify_process'
dotnet run --file "$moduleRoot\apm-packages\codex-profile-finalizer\scripts\finalize-codex-agent-profiles.cs" -- --global
```

APMがSkillとportable agentsをユーザー領域へ配布し、finalizerは契約を照合して子の3profile fieldだけを補完します。親は選択済みmodelを継続します。本文の不一致や同名agent衝突は上書きせず失敗します。[Adaptive install guide](apm-packages/adaptive-implementation-execution/docs/install-guide.md)を参照してください。

### 実装前に内部設計も対話して決めたい

[Design Pair Implementation Execution](apm-packages/design-pair-implementation-execution/README.md)をAdaptiveのpre-stageとして追加します。初回に判断する問い・事実と制約・選択肢の違い・暫定提案・不明点を一まとまりの資料で提示し、必ず人間の応答を待ちます。「A案ではこの制約を満たせないのでは？」「A案で確定」「残りはスキップ」と直接応答でき、ID選択だけのturnは不要です。スキップは判断のAdaptive委任であり、実装省略ではありません。confirmed Locked Decisionsだけを新たな拘束としてAdaptiveへ渡し、Design Pair単独ではimplementation orchestrationを所有しません。

```powershell
apm install suusanex/coding_agent_plan_and_verify_process/apm-packages/adaptive-implementation-execution --target copilot,codex,agent-skills --global
apm install suusanex/coding_agent_plan_and_verify_process/apm-packages/design-pair-implementation-execution --target copilot,codex,agent-skills --global
$apmUserHome = if ($env:OS -eq 'Windows_NT') { $env:USERPROFILE } else { $env:HOME }
$apmHome = Join-Path $apmUserHome '.apm'
$moduleRoot = Join-Path $apmHome 'apm_modules/suusanex/coding_agent_plan_and_verify_process'
dotnet run --file "$moduleRoot\apm-packages\codex-profile-finalizer\scripts\finalize-codex-agent-profiles.cs" -- --global
```

Design Pair manifestもAdaptive Skillとcanonical agentsをdependencyとして導入します。上の用途別Quickstartは、必要なpackageをAPMで導入してから共通finalizerを一度実行する構成です。

### PRレビューと修正を改善したい

[PR Review Remediation](apm-packages/pr-review-remediation/README.md)の`$pr-review-remediation`は、Ready PRに紐付くremote review evidenceを収集し、現在の親エージェントがfindingの採否判断、必要な修正、validation、commit、pushまでを同じ作業内で完了します。Adaptive Implementationは利用者が明示指定した場合だけ使う任意経路であり、repository外のlocal agent reviewerは起動しません。

```powershell
apm install suusanex/coding_agent_plan_and_verify_process/apm-packages/pr-review-remediation --target copilot,codex,agent-skills --global
```

PR Review RemediationはSkillとcollectorだけを導入し、独立agent、Codex agent profile、共通finalizerを必要としません。

初期設計と重要な設計変更について、明示的に許可されたtask内で目的との整合を確認する場合は[Persistent Purpose Review](apm-packages/persistent-purpose-review/README.md)を使います。実装reviewや自動修正を行いません。Codex Cloud では Skill を `--global` で導入し、親チャットから組み込みの子にレビューを依頼します。追加の CLI 認証や API キーは不要です。CLI 経路の導入手順は次のとおりです。

1. [Purpose Review Runner](apps/PurposeReviewRunner/README.md)のInstallとconfigを完了します。[最新Release](https://github.com/suusanex/coding_agent_plan_and_verify_process/releases/latest)からWindowsは`purpose-review-runner-win-x64.zip`、Linuxは`purpose-review-runner-linux-x64.tar.gz`を取得します。
2. 実行環境へSkillを導入し、Runnerを確認します。紹介するのはこの方式です。ほかのオプションは[APMの資料](https://microsoft.github.io/apm/reference/cli/install/)を参照してください。

```powershell
apm install suusanex/coding_agent_plan_and_verify_process/apm-packages/persistent-purpose-review --target agent-skills --global
purpose-review-runner version
```

このSkillはuser-invocableかつ`disable-model-invocation: true`で、ユーザーが明示的に起動した場合だけ使います。CLI 経路は Runner 0.7.0以上 / protocol v5を要求しますが、この版のRelease状態は未確認です。配布済みbuildがない場合は運用を開始せず、`apm update`だけでRunner binaryが更新されたとみなしません。`start --repository --input`と`continue --run --input`へJSON inputを渡し、初回自動レビュー予算（最大3 review rounds）を使い切った場合は`REVIEW_BUDGET_EXHAUSTED`で停止してユーザーによるスキップまたは追加レビュー許可を受け付けます。詳細はpackage READMEを参照してください。

### Planから実装・検証・残件判断まで抜けを防ぎたい

[Plan Coverage Check and Residual Decision Flow](apm-packages/plan-coverage-residual-flow/README.md)は、bounded Planをsource of truthとしてcoverageを追跡し、必要なimplementation / runtime / test design guardrail、Adaptive Implementation、verification、Residual Decisionをつなぎます。広い要求も`full-coverage` routeでArchitecture Slice ReadinessからResidual Decisionまで扱います。

各process packageの現時点のsupported installationはAPM経由です。Agent Plugins bundleは同じpackage-local canonical sourceから7 packageすべてで継続的に生成・検証し、direct plugin installを一律に通常導入方法とは扱いません。[Agent Plugins採用方針](docs/agent-plugin-adoption-strategy.md)と[runtime qualification matrix](docs/agent-plugin-runtime-qualification.md)で、APM・runtime qualification・direct deploymentの境界と昇格条件を定義しています。

必要なpackageをユーザー領域へ導入します。

```powershell
apm install suusanex/coding_agent_plan_and_verify_process/apm-packages/plan-coverage-residual-flow --target copilot,codex,agent-skills --global
$apmUserHome = if ($env:OS -eq 'Windows_NT') { $env:USERPROFILE } else { $env:HOME }
$apmHome = Join-Path $apmUserHome '.apm'
$moduleRoot = Join-Path $apmHome 'apm_modules/suusanex/coding_agent_plan_and_verify_process'
dotnet run --file "$moduleRoot\apm-packages\codex-profile-finalizer\scripts\finalize-codex-agent-profiles.cs" -- --global
```

APM global installがportable agentsとSkillを配布し、finalizerがportable contractを照合して必要なCodex profile fieldだけを補完します。Plan Coverage manifestはAdaptiveと共通finalizerをdependencyとして持つため、Adaptiveやfinalizer packageを別途installする必要はありません。implementation stageでDesign Pairを使う場合だけDesign Pair packageを追加します。

## Processの関係

| Process | 主な入口 | 他processとの関係 |
| --- | --- | --- |
| Adaptive Implementation | 既存Planからの実装 | 親の構造コード、人の実応答待機、承認後の子への直列委譲を所有する |
| Design Pair | 実装前のTarget Map対話 | Adaptiveの任意pre-stage。実装はAdaptiveへ渡す |
| PR Review Remediation | Ready PRのbaseline review / remediation | 現在の親が完結し、利用者が明示した場合だけAdaptiveを任意利用する |
| Persistent Purpose Review | 初期設計・重要変更の目的整合review | Runnerがlinked submissionと予算を管理し、実装reviewや修正は扱わない |
| Plan Coverage Residual Flow | Plan-first全体とcoverage管理 | Adaptiveを実装経路として含み、検証後の残件をResidual Decisionへ渡す |

## 通常使うprocessを一通り入れる

通常セットはAdaptive Implementation、Design Pair、PR Review Remediation、Plan Coverageです。Persistent Purpose Reviewはpurpose reviewが必要な実行環境へ追加します。CLI 経路の場合は先に[Purpose Review Runner](apps/PurposeReviewRunner/README.md)をOS user単位で一度導入し、その後にSkillを`--global`で入れます。Plan CoverageがAdaptiveと共通finalizerをdependencyとして導入するため、全部入りではAdaptive packageやfinalizer packageを重ねてinstallしません。

1. 任意のdirectoryからPlan Coverageをglobal installします。

   ```powershell
   apm install suusanex/coding_agent_plan_and_verify_process/apm-packages/plan-coverage-residual-flow --target copilot,codex,agent-skills --global
   ```

2. 同じ導入先repositoryでDesign PairとPR Review Remediationを追加します。Design Pairが利用するAdaptive agentsのため、必要なAPM installをすべて終えてから共通finalizerを一度実行します。PR Review Remediation自体はfinalizerを必要としません。

   ```powershell
   apm install suusanex/coding_agent_plan_and_verify_process/apm-packages/design-pair-implementation-execution --target copilot,codex,agent-skills --global
   apm install suusanex/coding_agent_plan_and_verify_process/apm-packages/pr-review-remediation --target copilot,codex,agent-skills --global
   $apmUserHome = if ($env:OS -eq 'Windows_NT') { $env:USERPROFILE } else { $env:HOME }
   $apmHome = Join-Path $apmUserHome '.apm'
   $moduleRoot = Join-Path $apmHome 'apm_modules/suusanex/coding_agent_plan_and_verify_process'
   dotnet run --file "$moduleRoot\apm-packages\codex-profile-finalizer\scripts\finalize-codex-agent-profiles.cs" -- --global
   ```

   Persistent Purpose Reviewを含める場合、他のprocessと同じglobal領域へ、[Persistent Purpose Review](apm-packages/persistent-purpose-review/README.md)の手順でSkillを実行環境へ導入します。CLI 経路では Runner も導入します。

Adaptive、Design Pair、Plan CoverageのQuickstartを個別に実行する場合は、APMの導入結果を確認してからfinalizerを実行します。PR Review Remediation単体では実行しません。Finalizerはagent本文を変更しません。明示済みprofileを更新する場合だけ、保守文書の手順に従って`--force`を使います。

## 開発支援ツール

### Goal Context Authoring

[Goal Context Authoring](apm-packages/goal-context-authoring/README.md)は、chat historyを含む自然言語資料からfree-form Goal Contextを作る任意toolです。chat専用ではなく、Goal Contextという文書形式自体もこのpackageへ依存しません。

```powershell
apm install suusanex/coding_agent_plan_and_verify_process/apm-packages/goal-context-authoring --target copilot,codex,agent-skills --global
```

### Implementation Shape Description（実装構造の説明）

[実装構造の説明](apm-packages/implementation-shape-description/README.md)は、新規スレッドで `$implementation-shape-description` にPRのURLを渡すと、内部機構ごとの実装内容と導入理由、依存関係、実行順序を説明します。要否の判断は人間に委ねます。更新・削除は[共通運用手順](docs/installation-and-maintenance.md#global-lifecycle)を参照してください。

```sh
apm install suusanex/coding_agent_plan_and_verify_process/apm-packages/implementation-shape-description --global --target copilot,codex,agent-skills
```

### Implementation Necessity Review（実装必要性レビュー）

[実装必要性レビュー](apm-packages/implementation-necessity-review/README.md)の`$implementation-necessity-review`は、PRの有無を問わず、実コードから正常利用を妨げる制約や機構を探す手動Skill（`user-invocable` / `disable-model-invocation: true`）です。PRやPurpose Review Runnerは不要で、修正は別依頼で扱います。更新・削除は[共通運用手順](docs/installation-and-maintenance.md#global-lifecycle)を参照してください。

```powershell
apm install suusanex/coding_agent_plan_and_verify_process/apm-packages/implementation-necessity-review --target copilot,codex,agent-skills --global
```

### Solution Shape Authoring

[Solution Shape Authoring](apm-packages/solution-shape-authoring/README.md)は、大きな実装計画や詳細設計の前に軽量な実現構成スケッチ（構成・責務配置、機能配置、代表的な実行経路）をMarkdownで作成する独立Skillです。作成したスケッチはそのまま共有できるほか、任意で[Persistent Purpose Review](apm-packages/persistent-purpose-review/README.md)の`proposal.body`や`evidence`へ渡せます（未添付でもPurpose Reviewの前提やblockerにはなりません）。

```powershell
apm install suusanex/coding_agent_plan_and_verify_process/apm-packages/solution-shape-authoring --global --target copilot,codex,agent-skills
```

### Completion Notification / Runtime / Inbox

| Component | 役割 | Installation scope |
| --- | --- | --- |
| [Codex Notification Runtime](scripts/codex-notification-runtime/README.md) | callbackごとにLocal Spoolへeventを保存するalways-on producer。decoratorなしでもgeneric `TURN_ENDED`を生成する | PCのuser-levelでOS userごとに一度setup |
| [Codex Local Inbox](apps/CodexLocalInbox/README.md) | Windows上でLocal Spoolを読み、Resume、Open result、Deleteを提供するconsumer | local Windows application |

通知はRuntimeをsetupして保存し、GUIで扱う場合はInboxをbuild / installします。InboxはAPM processではありません。

Runtimeはこのsource repositoryのrootからcurrent OS userへdry-run、install、checkの順で導入します。userが複数いるPCではuserごとに実行します。

```powershell
dotnet run --file .\scripts\codex-notification-runtime\install-codex-notification-runtime-local.cs -- --dry-run
dotnet run --file .\scripts\codex-notification-runtime\install-codex-notification-runtime-local.cs -- install
dotnet run --file .\scripts\codex-notification-runtime\install-codex-notification-runtime-local.cs -- --check
```

InboxはWindows上でsource repositoryのrootから起動します。build prerequisitesとpackaged appの制約はcomponent READMEを参照してください。

```powershell
dotnet run --project .\apps\CodexLocalInbox\CodexLocalInbox.csproj
```

## 詳細ドキュメントとmaintenance

複数packageにまたがるinstaller、runtime mirror、maintainer手順、validation matrixは[Installation and Maintenance](docs/installation-and-maintenance.md)を参照してください。

設計理由や検証記録は`docs/`、実行ごとのPlanとledgerは`plans/`にあります。`plans/**`はhistorical recordを含むため、一般ドキュメントの正本としては扱いません。
