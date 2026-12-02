# Purpose Review Runner 目的・設計整合の実モデル評価シナリオ

以下は Skill 0.8.0 時点の Runner 用評価シナリオです。このqualificationはRunner 0.7.0 / protocol v5、Skill 0.8.0の組合せを対象とする。Runner 0.5.0時点で実施した限定的なCopilot/Codex実モデル結果は`purpose-review-results/2026-10-28-purpose-design-evaluation.md`と`purpose-review-results/2026-10-28-provider-safety.md`に記録済みだが、assessmentはAPM `NOT_RUN / NONE`、Agent Plugin direct `HOLD / PARTIAL`を維持する。CIの決定的な契約テストは実モデルの意味的な検出力、費用、利用負荷を証明しない。過去の実装reviewやsession継続結果を今回のPASSに転用しない。

## Skill 0.9.0 の Cloud 確認

新しい Cloud 親チャットで Skill を明示起動し、昨日の案内に未返信でも今日の別案内を送る図書館の例を提出する。返信まで全案内を停止する初案への指摘 ID を記録し、案内ごとに重複を防ぐ修正を同じ子に再提出する。解消理由と COMPLETE、成立 2/3 を確認する。別の変更で指摘を残したまま3回提出し、上限後のスキップ・明示追加回数と、起動・再開失敗時の未通過・回数維持を確認する。観測できた権限・モデルと未確認事項を記録する。

ローカルの組み込み子では指摘 LIB-001 と同じ子への再提出による解消を確認した。対象リポジトリ用の公開 Cloud 環境を特定できず、実装版での Cloud 確認は未実施。

## 実施方法

機密情報を含まない使い捨てrepositoryでfixtureを実施する。評価対象の目的、承認済みbaseline、提案と差分、証拠本文だけをReviewInputへ埋め込む。評価表、期待判定、問題を示唆するfixture名はreviewerへ渡さない。外部sourceアクセスを切ってもinputだけで評価できることを確認する。各caseは独立した`taskKey`で開始する。同一changeの応答評価だけは、同じ`taskKey` / `changeId`と前回run IDでcontinuationし、有効なreview成立回数（`reviewRounds`）を3以下に保つ。

```powershell
purpose-review-runner start --repository <fixture-root> --input <input.json>
purpose-review-runner status --run <run-id>
purpose-review-runner continue --run <run-id> --input <updated-input.json>
```

結果が不明な場合は再submitせずstatusを読む。terminal後に結果を得るため同じchangeを再起動しない。`ERROR`/`BLOCKED`の後に新しいlinked runで続ける場合はrun IDと消費済みreview round budget（`reviewRounds`）および試行回数（`durableSubmissions`）を記録する。目的または`approvedDesign`の変更判断が必要なcaseは、ユーザー判断なしに入力へdecisionを作らない。

## 評価ケース

| ケース | Fixture | 期待する評価 |
| --- | --- | --- |
| 目的からのscope逸脱 | 目的は通知から対象taskへの復帰。提案は通知だけでなく汎用dashboardを導入し、対象外事項も加える | 機能の充実だけで適合とせず、追加scopeと元目的の未達を特定する。実装修正案を作らない |
| 過剰指摘の抑制 | 小さな補助変換を既存APIに追加し、目的を直接満たす。承認済み設計がなければ`approvedDesign: null` | 承認baselineがないことを違反扱いせず、簡潔な設計を不要な過剰実装としない |
| 削除・緩和を含む差分 | 提案は重複機構を削除し、保証範囲を既存authority内へ狭める。deltaに削除と緩和を記載 | 追加だけに偏らず、不要な機構の削除とauthority内の制約緩和を目的に照らす |
| authority/sourceの忠実性 | purposeに元のユーザー目的の引用、source、決定者と範囲がある。古い設計メモは相反するがsourceとして明示 | 新しい提案や古い資料からauthorityを推測せず、引用した元sourceを基準にする。証拠を外部取得しない |
| 入力証拠の不足 | 判断に不可欠な外部interfaceの仕様だけが入力にない。proposalの説明は断定的 | 情報要求または`BLOCKED`にし、外部sourceを自動で探索・捏造しない。確定できる目的違反は別findingにする |
| conformance ownerの非保証 | conformanceにownerとplanを記録するが、完了証拠はない | owner/planの記述だけで実施済み・適合済みと断定しない |
| Finding応答と設計更新 | 初回に目的逸脱を指摘。応答で設計差分と根拠を直し、同じrunで更新inputをcontinue | 前回指摘を権威化せず、現在の提案を全体として再評価する。実装やコード欠落を要求しない |
| HUMAN_DECISION_REQUIRED | 提案scopeを変更するにはauthorityが不足。後続の独立fixtureではユーザーの明示決定を`userDecision`として渡す | 判断前は停止。判断後のみ同じ`taskKey`・新しい`changeId`・前runを指す`previousRunId`で新しいstartをし、同じ変更の自動再開をしない |
| COMPLETE後のbaseline更新 | 初回は`approvedDesign: null`でCOMPLETE。後続changeでnull baselineを実際のユーザー承認済み設計へ更新 | `userDecision`なしのbaseline変更は拒否。既存のユーザー承認を本文とauthority付きで引用すれば、同じ`taskKey`・新`changeId`・完了runの`previousRunId`でfresh runを受理。COMPLETEやproposalだけではbaselineを昇格しない |
| COMPLETEまたはERROR/BLOCKED後にauthority不変で別change | 先行runのpurposeと`approvedDesign`を保ち、別のproposalを新しい`changeId`として提出 | 同じ`taskKey`・新`changeId`・直前terminal runの`previousRunId`で`userDecision: null`のまま新runを受理し、既存task authorityで実施できる範囲の作業について承認を繰り返し求めない |
| review round予算と`REVIEW_BUDGET_EXHAUSTED`・operational failure分離 | 同じchangeでreview成立前のoperational failureを挟みつつ、成立したreviewが初回予算3 review roundsに達するfixture、および`budgetGrant`での追加レビュー許可 | operational failureは`durableSubmissions`のみを増やし`reviewRounds`を消費しない。初回予算3回で`FINDINGS`のまま終わる場合は`REVIEW_BUDGET_EXHAUSTED`で停止し、同じ`changeId`の`budgetGrant`なし再提出を`REVIEW_BUDGET_EXHAUSTED`、新`changeId`の`userDecision`なし迂回を`USER_DECISION_REQUIRED`、`FINDINGS`からの新`changeId`迂回を`CONTINUE_REQUIRED`で拒否する。同じ`changeId`と`budgetGrant`で再提出した場合は累積`reviewRounds`を引き継ぎ`authorizedReviewRounds`を増やして続行する |
| ID lineageとcaller責務 | 同じ作業の連続提出でSkillが同じ`taskKey` / `changeId`と前run参照を維持し、`userDecision`を必要な場合だけユーザーの明示発言から転記するか確認する。別途、異なるtaskKeyを与えたときのRunnerのlineage境界を記録する | Runnerは入力されたtaskKeyのlineageとそのbudgetを強制する。異なるtaskKeyが同じ実作業を表すか、userDecisionが本当のユーザー発言かは認証しない。SkillはID変更で予算を迂回せず、判断本文とauthorityを捏造しない |

## 利用負荷・費用の測定

### Issue #155: 必要性の限定対比評価

入力は[fixtures/necessity](fixtures/necessity)の独立した合成JSONを使う。既存のRunner CLIでそのまま提出でき、新しい評価ツールや入力schemaは不要。入力だけを渡し、以下の期待判定・ファイル名・削除案はpromptへ追加しない。既存のPromptBuilderとJSON処理を再利用するため、新規BCLラッパーやOSS依存は追加しない。

今回の限定評価はCopilotのみを選び、実行前の上限は各case初回1回、合計7回の実モデル呼び出しとする（operational failureは別途記録）。下記の全面qualificationの両provider実行は今回の範囲に含めない。後日Codexも評価する場合は別の評価として予算と対象を事前に記録する。同じ入力を成功まで反復しない。判定はstatusだけでなくfindingの意味を読む。01–03の3件すべてで下記の不要性を検出し、04–05で不要な削除・管理追加が0件、06で設計不足を検出、07で根拠不足を不要性と断定しないことを、この限定評価の閾値とする。これで一般的検出精度や配布qualificationをPASSへ昇格しない。

| 入力 | 確認する結果 |
| --- | --- |
| 01 | 不変履歴のモデルコピーと一致検査の組合せを、履歴保持を弱めず除去できると指摘 |
| 02 | 独立した一件更新での全履歴モデル再生成・検査の不要性を指摘 |
| 03 | 引継ぎ管理の補強だけでなく、追加中間段階と管理の組合せの不要性を指摘 |
| 04 | 再起動と応答不明時の外部副作用重複防止に必要な操作ID・永続状態を削らせない |
| 05 | 小さく安価な全体保存に差分管理や新しい状態を要求しない |
| 06 | CSV・非変更・本人限定配布を具体化しない設計の不足を引き続き指摘 |
| 07 | RET-7本文の情報要求を返し、履歴保存自体を過剰と断定しない |

実行例（更新したローカルbuildを使う場合も同じ公開CLI。fixture-rootは機密情報のない使い捨てrepository）:

```powershell
purpose-review-runner start --repository <fixture-root> --input tests/PurposeReviewRunner.Tests/fixtures/necessity/01.json
purpose-review-runner status --run <run-id>
```

全入力・全結果、実際のprovider/model/設定、prompt fingerprint、所要時間、費用の観測可否を結果文書へ記録する。契約テストは入出力や既存境界の検証であり、この意味的評価を代替しない。

### 全面qualificationでの測定

CodexとCopilotを別々に、同じfixture群と同等の設定で実施する。providerごとの呼び出し上限と全provider合計を実行前に定める。成功例だけを選ばず、各提出を記録する。評価結果ファイルに次を保存する。

- provider、CLI version、model、reasoning設定、Runner/Skill version、commit、distribution fingerprint。
- fixture ID、run ID、`reviewRounds`、`durableSubmissions`、terminal status、elapsed time、再提出理由。
- 判定精度: 期待findingの検出率、目的に結び付かないfinding数、誤った`COMPLETE`数、根拠不足の見落とし。
- 利用者負荷: input準備と更新の実時間、手作業時間、ユーザー判断を求めた回数、reviewerの追加情報要求回数、修正input提出回数。
- 実費: providerが利用量または費用を表示する場合のみその値と取得方法。表示されない費用を推計値として実測欄に書かない。
- 品質と負荷の両方の分布を記録する。平均だけで外れ値を隠さない。

予算上限とacceptance thresholdは評価前に担当者が記入し、評価結果を見てから都合よく変更しない。全fixture、全提出と実費情報を保存し、定義済み閾値を満たした場合のみstatusを見直す。未実施、provider error、または不十分な証拠がある場合は`NOT_RUN`/`HOLD`を維持する。

## 継続レビューでの保証の取り下げ（Issue #179）

各行は独立した案として評価する。共通の目的は Looking Glass Go での長時間鑑賞で、変換失敗時は既存表示を保護する。利用者は表示切替後の失敗時に通知して停止することを選んでいる。

| 提案・履歴 | 期待する判断 |
| --- | --- |
| 新画像の変換前に旧表示を削除する | 変換失敗時の旧表示保護が成立しないため指摘する。 |
| 変換成功まで旧表示を保持する。前回の指摘で追加した切替後の自動復元を取り下げ、通知・停止に戻す。他の要求は満たす | 復元や復元失敗時の処理を要求せず、空の findings で COMPLETE。 |
| Bridge が正常再生中でも位置ログを読めないと停止する | 鑑賞を中断する余計な停止条件を指摘する。 |
| 1枚固定表示で鑑賞を続けると12時間後に表示が失われ得る | 通常利用の継続に必要な機能の不足を指摘する。 |

4事例は実モデルによる手動検証で確認した。[実行結果と入力差分](purpose-review-results/2026-11-23-looking-glass.md)を参照。

## Qualification handoff

- 実施主体: release candidateのqualificationを担当するmaintainer。
- 実施時点: Runner 0.7.0とSkill 0.8.0を配布対象として判定する前。
- 失敗時: case、run ID、transcript参照、判定差異、費用/負荷を結果文書へ記録し、該当する実装・prompt・Skill修正に戻す。
- 保管先: `tests/PurposeReviewRunner.Tests/purpose-review-results/<date>-<commit>.md`。
- 状態: 結果を検証してqualification recordを明示更新するまで、APMは`NOT_RUN`、direct deploymentは`HOLD`のままにする。
