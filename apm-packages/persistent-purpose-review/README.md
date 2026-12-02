# Persistent Purpose Review

改修時は、今回の目的と影響される既存目的を根拠本文・出典・権限付きで既存の`purpose`へ継承します。`proposal.body` / `proposal.delta`には変更対象、変更前後、制約と発動条件、適用範囲と別操作への影響、守る目的と根拠、通常利用場面を示します。提出元が実際の変更差分と照合し、明示許可済みタスクで重要変更が生じた場合は採用・完了扱い前に再提出します。

継続目的・利用場面・承認済み判断の変更は、適切な既存文書へ同じ実装PRで反映し、通常レビューで整合を確認します。変更なしは理由付き更新不要とできます。自由形式、明示起動、既存JSON schema、reviewerの入力限定・非コード探索は維持します。`COMPLETE`は入力完全性、承認、実装適合や文書更新完了の保証ではありません。

`$persistent-purpose-review`は、明示的に許可されたtaskで、元の目的と提案設計の整合を独立reviewerに確認させるAPM Skillです。対象は初期設計と重要な設計変更です。通常の実装完了やverificationを契機に自動起動しません。findingだけ、または実装不足だけを理由に開始せず、実装修正やコード品質レビューを担当しません。

元の利用場面と承認済み制約を保てるなら、設計担当者は過去の指摘に応じて加えた保証を取り下げられます。レビュー担当者は、その保証だけに由来する異常系の対処を求めず、現在の案で通常利用を妨げる条件や不足する機能を評価します。

Skillはuser-invocableで、`disable-model-invocation: true`を維持します。Codex Cloud は親チャットの組み込みサブエージェントを使います。Codex CLI・GitHub Copilot CLI は別途導入する Runner を使います。

## Codex Cloud で使う

Cloud タスクの実行ユーザーに Skill を導入し、新しい親チャットで明示的に起動します。

```sh
apm install suusanex/coding_agent_plan_and_verify_process/apm-packages/persistent-purpose-review --target agent-skills --global
```

> $persistent-purpose-review を使い、組み込みサブエージェントにこの設計の目的レビューを依頼してください。

親チャットから子を起動し、同じ子へ継続依頼できる環境で利用できます。子 CLI のログインや API キー設定は不要です。指摘には同じチャットで応答してください。成立したレビューの初回上限は3回です。起動・再開失敗は未通過として伝えます。[Cloud の実行手順](.apm/skills/persistent-purpose-review/references/codex-cloud.md)

先行実験では同じ子への再提出と前回指摘の想起を確認しました。ツール利用や探索を禁じる指示を子に渡します。Cloud 上での実効権限の隔離、ツールの強制無効化、子の実効モデルは未確認です。モデル指定は任意で、実験時の GPT-6 Luna は利用条件に含みません。[Issue #183 の実験記録](https://github.com/suusanex/coding_agent_plan_and_verify_process/issues/183)

## CLI 経路の前提条件

- APM CLIが利用できること。
- reviewerとしてCodex CLIまたはGitHub Copilot CLIのいずれかが導入・認証済みであること。Grok Buildはreview providerとして対応しませんが、Runnerを呼び出すcallerとしては利用できます。
- `purpose-review-runner` 0.7.0以上、protocol v5のRunner buildがあること。
- Runnerのconfigでproviderを`codex`または`copilot`に設定し、`profile`は`null`にすること。

Runner 0.7.0 / protocol v5のReleaseと実モデル評価は、この変更時点で未確認です。導入前にversionとreleaseの存在を確認し、必要なRunner buildが配布されていない場合はSkillの運用を開始しないでください。`apm update --global`だけではRunner binaryは更新されません。

## CLI 経路の導入

Runnerの現在の配布状態、導入、configは[Purpose Review Runner README](../../apps/PurposeReviewRunner/README.md)を参照してください。Runnerを導入し、provider CLIの認証を済ませた後、Skillをuser-scopeで導入します。

```powershell
apm install suusanex/coding_agent_plan_and_verify_process/apm-packages/persistent-purpose-review --target agent-skills --global
purpose-review-runner version
```

`version` JSONでprotocol v5、Runner 0.7.0以上を確認します。実行前に必ずSkill自体を明示的に起動します。

```text
$persistent-purpose-review を起動し、許可済みの設計変更をpurpose reviewしてください。
```

## Runner の入力と CLI

各提出で`schemaVersion: 1`のJSON inputを用意します。ユーザーの目的・authorityの引用とsource、承認済みbaseline（存在しなければ`null`）、設計全体とbaselineからの追加・削除・緩和を含むdelta、証拠本文、findingへの応答、要件ごとのconformance申告を埋め込みます。`userDecision`（purpose / approvedDesign変更または別change開始時のユーザー判断）と`budgetGrant`（`REVIEW_BUDGET_EXHAUSTED`後の追加レビュー許可）は既定で`null`です。事前に作成したSolution Shapeがある場合は、設計案そのものなら`proposal.body`、補助資料なら`evidence`に任意で含められます。Runnerやreviewerにsourceを取りに行かせず、入力内の証拠を使います。conformance記録はownerの実施を保証しません。

初回は`start --repository <path> --input <json>`、同じrunでの再提出は`continue --run <uuid> --input <json>`、状態確認は`status --run <uuid>`です。各continueで完全な最新inputを渡します。同一changeの`taskKey`と`changeId`はlinked runを通じて維持し、有効なreviewが成立した回数（`reviewRounds`）の初回自動レビュー予算は最大3回（`authorizedReviewRounds`初期値3）です。review成立前のoperational failureは`durableSubmissions`に記録されますが、`reviewRounds`は消費しません。承認済み予算内で解決しない場合、Runnerはterminal `REVIEW_BUDGET_EXHAUSTED`で停止します。停止時は未解決finding・消費予算・リスクを報告し、**レビューをスキップする**（未通過のまま終了し、`COMPLETE`扱い・別`changeId`での予算リセットに流用しない）か、**追加レビューを許可する**（同じ`taskKey`/`changeId`、`userDecision: null`、追加回数と根拠を示す`budgetGrant`付きでlinked runを`start`し、累積`reviewRounds`と履歴を引き継いで`authorizedReviewRounds`を増やす）の2択をユーザーに求めます。continue inputは初回start時の`previousRunId`値を保ちます。terminal `ERROR`/`BLOCKED`後は同じchangeなら同じIDsと直前run参照で新しいlinked runを`start`し、既に消費した`reviewRounds`とreview履歴（および拡大済みの`authorizedReviewRounds`）を引き継ぎます。purposeと`approvedDesign`を変えずに`ERROR`/`BLOCKED`後に異なるchangeを始める場合は、残予算内で新しい`changeId`と直前run参照で`start`でき、`userDecision`は不要です（予算を使い切っている場合は`budgetGrant`または新`changeId` + `userDecision`が必要です）。purposeまたは`approvedDesign`を変更する場合は、新しい`changeId`と`userDecision`が必要です。`HUMAN_DECISION_REQUIRED`後はユーザー判断を得て新しい`changeId`と`userDecision`で新しいchangeをstartします。`FINDINGS`からは新しい`changeId`で逃げることはできず、必ず同じrunを`continue`します。

## 非同期reviewの待機

`start` / `continue`が`RUNNING`を返したら、同じrun IDの`status --run`を確認します。`RUNNING`は待機継続、`FINDINGS`は`terminal: false`でも待機区切りとしてfindingを処理する正常状態です。`terminal: true`をFINDINGSの通知条件にせず、`COMPLETE`まで結果を捨てたりしません。`COMPLETE`、`REVIEW_BUDGET_EXHAUSTED`、`HUMAN_DECISION_REQUIRED`、`BLOCKED`、`ERROR`はterminal結果としてそれぞれ報告し、後者4状態を完了・承認として扱いません。

Grok Buildのheadless実行（`-p --output-format streaming-json`等）では、`long-running-background-tasks`の`monitor`登録とturn終了に待機を委ねません。1回の`status --run`を1回の前景terminal tool callで確認し、結果を同じprompt turnへ受け取ってから次のcallを判断します。15分のloopを1回のshell commandへ入れず、`RUNNING`の場合は15秒以下の独立した前景wait callだけを行い、その完了後に次のstatus callを発行します。callがtimeoutまたはbackground化した場合は、そのtaskや再起床を待機に使わずerrorとして停止・報告します。初回RUNNING時の絶対deadlineを保持し、status callの開始前と完了後にdeadlineを比較します。15分たっても`RUNNING`なら、またはstatus callがdeadline後に完了した場合はreview結果を受理・再submitしません。各状態の必須payload（`FINDINGS`の1件以上のfinding、`BLOCKED`のmessage/informationRequests、`ERROR`のcode/message等）もJSON parse後に検証します。同じrun IDのterminal `ERROR`はexit codeが非0でもpayload検証後に`ERROR`として報告し、それ以外の非0 exit、JSON parse failure、状態欠落、不正な`status` / `terminal`組合せ、payload欠落は成功扱いにしません。対話モードのmonitor利用は禁止しませんが、FINDINGSを非terminalのまま通知し、headlessの再起床を未確認の前提にしません。

`priorReviewHistory`はRunner管理のfieldです。user inputから省略し、ERROR / BLOCKED後のlinked runやcontinueに過去履歴を手作業で混ぜないでください。

Runnerはcallerが提示したIDからlineageと予算を管理します。異なる`taskKey`が同じ実質的作業を指すことや、`userDecision`のbody/authorityが実際のユーザー発言かどうかは推測・認証しません。Skillは同じ作業のIDを保ちます。`userDecision`にはユーザーが実際に行った判断を原文引用し、発言・文書などの出典と対象範囲を記録します。目的または`approvedDesign`を前回inputから変更する場合、Runnerは新しい`changeId`と`userDecision`を要求します。承認が既に記録されているなら、その既存の判断・authorityを引用して使い、同じpermissionを再度求めません。

`HUMAN_DECISION_REQUIRED`後にユーザーが新しいscopeを実際に決めた場合、同じ`taskKey`、新しい`changeId`、terminal runを指す`previousRunId`、判断を引用した`userDecision`で新しい`start`を行います。これは新たなchangeとしてreviewします。同じchangeを自動再開する用途には使いません。

`COMPLETE`はそのreviewの完了であり、proposalや承認済み設計baselineの承認ではありません。完了後に別の重要変更を始める場合、同じ`taskKey`、新しい`changeId`、最新の完了runを指す`previousRunId`で完全なinputを付けて`start`します。`approvedDesign`は実際にユーザーが承認したbaselineだけを示します。ユーザーが既に承認を明示している場合は、その判断と出典を`userDecision`に記録してbaselineを更新します。別途同じ承認を再度求めません。実際の承認がなければ前のbaseline（nullならnull）を維持し、提案を承認済みとして扱いません。

`COMPLETE`はレビュー工程の完了を示します。ユーザー承認、設計適合の独立実証、実装完了、実行時conformanceの保証を示しません。レビュー結果を設計責任者へ返し、判断が必要な事項を明示します。

## Review境界

- reviewerは目的、承認済みbaseline、提案設計、差分、提示証拠の整合を評価します。
- 必要な設計の不足だけでなく、目的内でも不要な処理・状態・境界・重複を評価します。削除・統合の余地を現在の利用ケースと制約に結び付け、必要な保証を削らせる指摘や、説明不足だけの断定を避けます。必要な場合だけ既存の`proposal.body`に代表的一件の経路や扱う情報を短く補足し、入力schemaや必須成果物は増やしません。
- Solution Shape（構成・責務配置、機能配置、代表的な実行経路の軽量スケッチ）の添付は任意です。Solution Shape作成や`solution-shape-authoring`呼び出しをreview開始の前提にせず、未添付をfindingやblockerにしません。Solution Shapeを作成しても`approvedDesign`へ自動昇格せず、特定のファイル名・見出し・行数・図法も強制しません。
- implementationの不足をfindingに変換して修復したり、レビューのためにコードを調査したりしません。
- ユーザーが明示的に許可した範囲内で、初期設計や重要な変更を扱います。些細な変更やfindingだけを理由に提出しません。
- 目的の変更やscope追加のauthorityがなければ推測で補わず停止します。

## Provider実行境界

Runnerはrepository外の作業directoryでprovider CLIを起動し、埋め込まれたreview inputだけをpromptとして渡します。continueは同じprovider sessionを使います。provider CLI versionの完全一致はruntime hard-fail条件とせず、Codexのfeature一覧やCopilotのMCP一覧など事前判定できる探索抑制guardrailはbest-effortで適用します（CLI側で利用不能なguardrailがあってもそれ自体をruntime incompatibilityとはせず、残りのguardrailで続行します）。CodexではCLIの通常read-only設定を使い、role promptでrepository探索、外部調査、tool invocation、他agentへの委譲を禁じます。Codex host environmentに追加機能が残る可能性があるため、このprompt上の制約を完全なcapability isolationとして扱いません。SkillやRunnerが独自の認証・隔離基盤を提供するものでもありません。Copilotでは既に確認した、より強い制限設定を維持します。詳細は[provider安全性とruntime評価](../../tests/PurposeReviewRunner.Tests/purpose-review-results/2026-10-28-provider-safety.md)を参照してください。

## Runtime qualification

目的内の不要性審査については、[2026-11-10の限定評価](../../tests/PurposeReviewRunner.Tests/purpose-review-results/2026-11-10-necessity.md)でCopilotの7件の合成入力を確認しました。過剰処理の検出と必要な機構の維持を対比しています。旧promptとの改善率、Codexでの同評価、反復利用の負荷は未確認であり、以下の配布qualification状態は変更しません。

Copilot CLIでは初期設計、finding修正、重要変更および限定contrast fixtureを実行しました。Codexではread-only設定でrepository外のcwd、input-only stdin、同一session resumeを使ったsynthetic fixtureを実行し、finding後に修正案がcompleteとなることを確認しました。一方でhost `functions` / `collaboration` tool namespaceはmetadata上に残り、実行イベントが0件だった観測を完全なcapability isolationの証明とは扱いません。実測は限定的なためqualification statusはdirect deployment `HOLD / PARTIAL`であり、APM distributionは`NOT_RUN / NONE`のままです。詳細とシナリオは[qualificationシナリオ](../../tests/PurposeReviewRunner.Tests/purpose-review-scenarios.md)、[provider safety/runtime evidence](../../tests/PurposeReviewRunner.Tests/purpose-review-results/2026-10-28-provider-safety.md)、[Agent Plugin runtime qualification](../../docs/agent-plugin-runtime-qualification.md)を参照してください。過去の実装reviewやprovider継続実験から、目的・設計reviewの検出力や利用負荷を推定しません。

Grok Build headless callerについては、2026-11-14にCodex Agent Facade経由で短い前景terminal callへstatus確認と15秒waitを分割する実機試験を行いました。隔離したprovider fixtureで`RUNNING`を45秒継続させ、Grokは初回`RUNNING`から66.409秒後に`FINDINGS / terminal:false`を取得し、同じrunを`continue`して`COMPLETE`まで進みました。さらに実設定のCodex providerでも約38秒後の`FINDINGS / terminal:false`を同じturnで処理し、同じrunを`continue`して`COMPLETE`へ進みました。両試験でstatusとwaitは別call、全callは前景で完了し、monitor/background callは0件でした。15分wall-clockの長時間試験は未実施です。詳細は[Grok Build headless短時間分割polling検証](../../tests/PurposeReviewRunner.Tests/purpose-review-results/2026-11-14-grok-headless-short-poll.md)を参照してください。

## Maintenance

`apm update --global`はSkillを更新します。Runnerは独立して更新します。protocol v5はv4と非互換であり、Runner 0.7.0は0.6.0の旧job/state schemaとも非互換です。既存runを移行・再構築せず、旧runは旧Runnerで扱い、新しいrunだけ新しいRunnerで開始してください。詳細は[compatibility note](../../docs/purpose-review-runner-compatibility.md)と[maintainer reference](../../docs/purpose-review-runner-maintenance.md)を参照してください。

## Agent Plugin artifact

process semanticsの正本はこのpackageの`.apm/**`です。Agent Plugin artifactはrepository共通builderで一時stageへ生成して検証します。

```powershell
pwsh -NoProfile -File scripts/agent-plugins/build-agent-plugin.ps1 -Package persistent-purpose-review
pwsh -NoProfile -File scripts/agent-plugins/validate-agent-plugin-package.ps1 -Package persistent-purpose-review
```

APMがsupported distributionです。direct deploymentの未観測behaviorをPASSへ昇格しません。

global update / uninstallと旧local配置の整理は[共通運用手順](../../docs/installation-and-maintenance.md#global-lifecycle)を参照してください。APM v0.26.0では標準runtime homeを利用します。

Runner 0.7.1 から、制約に該当しても完遂できる利用場面と、制約を外すと失う要求を同じ提出入力から検討します。この指示の更新は Runner の更新で反映されます。
