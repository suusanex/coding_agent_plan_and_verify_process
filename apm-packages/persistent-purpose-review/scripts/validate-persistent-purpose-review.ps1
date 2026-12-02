[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$packageRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$skillPath = Join-Path $packageRoot '.apm/skills/persistent-purpose-review/SKILL.md'
$paths = @(
    (Join-Path $packageRoot 'apm.yml'),
    (Join-Path $packageRoot 'README.md'),
    $skillPath,
    (Join-Path (Split-Path $skillPath) 'references/codex-cloud.md'),
    (Join-Path $packageRoot 'scripts/test-apm-package-install.ps1'),
    (Join-Path $packageRoot 'tests/agent-plugin/contract.json'),
    (Join-Path $packageRoot 'tests/agent-plugin/qualification.json'),
    (Join-Path $packageRoot '../../tests/PurposeReviewRunner.Tests/purpose-review-results/2026-10-28-provider-safety.md'),
    (Join-Path $packageRoot '../../tests/PurposeReviewRunner.Tests/purpose-review-results/2026-11-14-grok-headless-short-poll.md')
)
foreach ($path in $paths) {
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Missing package file: $path" }
}

$manifest = Get-Content -Raw -LiteralPath (Join-Path $packageRoot 'apm.yml')
$skill = Get-Content -Raw -LiteralPath $skillPath
$cloudGuide = Get-Content -Raw -LiteralPath (Join-Path (Split-Path $skillPath) 'references/codex-cloud.md')
if (-not $skill.Contains('(references/codex-cloud.md)')) { throw 'Cloud review instructions are unreachable.' }
foreach ($required in @('fork_turns: "none"', '完全な最新入力', '同じ子に送る', '成立回数を 0、上限を 3',
    '独立判定未取得、成立 0/3', '再開・履歴照合ができない場合はそこで停止', 'REVIEW_BUDGET_EXHAUSTED', 'budgetGrant')) {
    if (-not $cloudGuide.Contains($required)) { throw "Missing Cloud review contract: $required" }
}
$readme = Get-Content -Raw -LiteralPath (Join-Path $packageRoot 'README.md')
$safetyEvidence = Get-Content -Raw -LiteralPath (Join-Path $packageRoot '../../tests/PurposeReviewRunner.Tests/purpose-review-results/2026-10-28-provider-safety.md')
$shortPollEvidence = Get-Content -Raw -LiteralPath (Join-Path $packageRoot '../../tests/PurposeReviewRunner.Tests/purpose-review-results/2026-11-14-grok-headless-short-poll.md')
$contract = Get-Content -Raw -LiteralPath (Join-Path $packageRoot 'tests/agent-plugin/contract.json') | ConvertFrom-Json
$qualification = Get-Content -Raw -LiteralPath (Join-Path $packageRoot 'tests/agent-plugin/qualification.json') | ConvertFrom-Json
$frontmatter = [regex]::Match($skill, '(?s)\A---\r?\n(.*?)\r?\n---').Groups[1].Value
if ([string]::IsNullOrWhiteSpace($frontmatter)) { throw 'Skill frontmatter is missing.' }

if ($frontmatter -notmatch '(?m)^user-invocable:\s*true\s*$' -or $frontmatter -notmatch '(?m)^disable-model-invocation:\s*true\s*$') {
    throw 'Skill must remain user-invocable and disable model invocation.'
}
if ($frontmatter -notmatch '(?im)^description:.*explicitly invokes' -or $frontmatter -notmatch '(?im)^description:.*Do not select automatically') {
    throw 'Skill description does not preserve the explicit-only invocation contract.'
}
if ($skill -notmatch 'ユーザーが明示的に起動した場合だけ使用' -or $skill -notmatch 'モデルが自動選択してはならない') {
    throw 'Skill body does not preserve the explicit-only invocation contract.'
}

if ($manifest -notmatch '(?m)^name:\s*persistent-purpose-review\s*$' -or $manifest -notmatch '(?m)^version:\s*0\.9\.0\s*$') {
    throw 'APM package identity/version is invalid.'
}
if ($manifest -notmatch '(?ms)^targets:\s*$.*^\s+- copilot\s*$.*^\s+- codex\s*$.*^\s+- agent-skills\s*$') {
    throw 'APM package targets are invalid.'
}
if ($skill -notmatch 'protocolVersion.*`5`' -or $skill -notmatch '0\.7\.0' -or $skill -notmatch 'schemaVersion.*1') {
    throw 'Skill does not require Runner 0.7.0 / protocol v5 / input schema 1.'
}
if ($skill -notmatch 'start --repository.*--input' -or $skill -notmatch 'continue --run.*--input' -or $skill -notmatch 'status --run') {
    throw 'Skill CLI usage does not match the public protocol v5 commands.'
}
foreach ($field in @('taskKey', 'changeId', 'previousRunId', 'purpose', 'approvedDesign', 'proposal', 'evidence', 'responses', 'conformance', 'userDecision', 'budgetGrant')) {
    if ($skill -notmatch ('"' + [regex]::Escape($field) + '"')) { throw "ReviewInput example is missing field: $field" }
}
if ($skill -notmatch '削除・緩和' -or $skill -notmatch 'null' -or $skill -notmatch '記録されたownerが実行・確認したことをRunnerやreviewerが保証') {
    throw 'Input guidance omits full proposal delta, nullable baseline, or conformance owner boundary.'
}
if ($skill -notmatch '初回自動レビュー予算は最大3回' -or
    $skill -notmatch 'authorizedReviewRounds' -or
    $skill -notmatch 'reviewRounds' -or
    $skill -notmatch 'REVIEW_BUDGET_EXHAUSTED' -or
    $skill -notmatch 'レビューをスキップする' -or
    $skill -notmatch '追加レビューを許可する' -or
    $skill -notmatch 'terminal' -or
    $skill -notmatch '識別子を変えたりして上限を回避しない' -or
    $skill -notmatch '既に消費したreview round数（`reviewRounds`）と過去履歴（および拡大済みの`authorizedReviewRounds`）を引き継ぐ') {
    throw 'Skill does not preserve linked review round budget, REVIEW_BUDGET_EXHAUSTED flow, and terminal rules.'
}
if ($skill -notmatch 'Grok Buildのheadless実行' -or
    $skill -notmatch '-p --output-format streaming-json' -or
    $skill -notmatch '同じprompt turn' -or
$skill -notmatch '1回の`status`確認を1回の短いterminal tool call' -or
$skill -notmatch '15分のloopを1回のcommandへ入れない' -or
$skill -notmatch 'backgroundへ移行' -or
    $skill -notmatch 'long-running-background-tasks.*monitor' -or
    $skill -notmatch '15秒' -or
$skill -notmatch '15分' -or
$skill -match '(?m)^\s*do\s*\{' -or
$skill -match 'while\s*\(\$true\)') {
    throw 'Skill does not define bounded same-turn polling for Grok Build headless callers.'
}
if ($skill -notmatch 'RUNNING' -or
    $skill -notmatch 'FINDINGS`は正常な非terminal状態' -or
    $skill -notmatch '`terminal: true`を`FINDINGS`の通知・受領条件にしてはならず' -or
    $skill -notmatch 'HUMAN_DECISION_REQUIRED' -or
    $skill -notmatch 'REVIEW_BUDGET_EXHAUSTED' -or
    $skill -notmatch 'BLOCKED' -or
    $skill -notmatch 'ERROR' -or
    $skill -notmatch '\$statusExitCode = \$LASTEXITCODE' -or
    $skill -notmatch '\$statusFinishedAt = \[DateTimeOffset\]::UtcNow' -or
    $skill -notmatch '\$statusFinishedAt -ge \$deadline' -or
    $skill -notmatch 'status callがdeadline到達後に完了した場合' -or
    $skill -notmatch '\$output\.status -ne ''ERROR''' -or
    $skill -notmatch '同じrun ID、`ERROR`、`terminal: true`、`error\.code` / `error\.message`を持つ単一JSON' -or
    $skill -notmatch 'FINDINGS must contain at least one finding' -or
    $skill -notmatch 'REVIEW_BUDGET_EXHAUSTED must contain a message, authorizedReviewRounds, and at least one finding' -or
    $skill -notmatch 'BLOCKED must contain a message and informationRequests' -or
    $skill -notmatch 'ERROR must contain an error code and message' -or
    $skill -notmatch 'COMPLETE must contain no findings' -or
    $skill -notmatch 'HUMAN_DECISION_REQUIRED must contain a message' -or
    $skill -notmatch 'Write-Output \$raw' -or
    $skill -notmatch 'terminalByStatus' -or
    $skill -notmatch '\$remaining = \$deadline - \[DateTimeOffset\]::UtcNow' -or
    $skill -notmatch '\[Math\]::Min\(15000, \[Math\]::Ceiling\(\$remaining\.TotalMilliseconds\)\)' -or
    $skill -match 'Start-Sleep -Seconds 15' -or
    $skill -notmatch 'parse failure') {
    throw 'Skill does not define nonterminal FINDINGS, terminal-state handling, or polling failure behavior.'
}
if ($skill -notmatch '初期設計' -or $skill -notmatch '重要な変更' -or $skill -notmatch 'findingが出たことだけ' -or $skill -notmatch '実装不足だけ') {
    throw 'Skill review triggers or scope boundary are incomplete.'
}
if ($skill -notmatch '目的の引用文と根拠sourceはinputへ埋め込む' -or $skill -notmatch '承認を代行しない') {
    throw 'Skill does not preserve source-embedded authority and review/approval separation.'
}
if ($skill -notmatch 'Solution Shape' -or
    $skill -notmatch 'proposal\.body' -or
    $skill -notmatch 'evidence' -or
    $skill -notmatch 'solution-shape-authoring.*前提にせず' -or
    $skill -notmatch 'findingや停止理由にしない' -or
    $skill -notmatch '`approvedDesign`へ自動昇格させない') {
    throw 'Skill does not document optional Solution Shape boundary and non-promotion contract.'
}
if ($skill -notmatch '`COMPLETE`はレビューの完了だけを示し、提案や目的の承認を意味しない' -or
    $skill -notmatch '同じ`taskKey`、新しい`changeId`、直近の`COMPLETE` runを指す`previousRunId`' -or
    $skill -notmatch '実際に承認済みのbaselineだけ' -or
    $skill -notmatch '実際のユーザー承認の根拠がなければ`approvedDesign`を直前baselineのまま' -or
    $skill -notmatch '既存の発言・文書を引用してauthorityを示し、同じ承認を再度求めない' -or
    $skill -notmatch 'purposeと`approvedDesign`が前回inputから不変なら`userDecision`は不要であり、purposeまたは`approvedDesign`を変更する場合のみRunnerが新しい`changeId`と`userDecision`を要求する') {
    throw 'Skill must distinguish COMPLETE from approval and document explicit baseline changes, source reuse, and authority-based distinct-change decisions.'
}
if ($skill -notmatch 'repositoryとは別の作業directory' -or $skill -notmatch 'review inputから作ったpromptだけをstdinへ渡す' -or
    $skill -notmatch 'repository探索、外部調査、ツール呼び出し、委譲を明示的に禁じる' -or
    $skill -notmatch '完全なcapability isolationを意味しない' -or $skill -notmatch '独自の認証・隔離基盤を追加せず') {
    throw 'Skill must state the external-cwd, input-only, role-prompt, and residual-capability boundary.'
}
if ($skill -notmatch 'Copilot CLIでは実機確認済みのより制限されたprovider設定を維持する') {
    throw 'Skill must preserve the verified stricter Copilot provider configuration.'
}
if ($skill -match '(?im)^\s*(?:Grok|grok)\s*:' -or $skill -match 'grok --|--context|work --run|--session-id|--resume|--model|reasoning-effort') {
    throw 'Skill contains removed provider invocation or duplicates runner-owned invocation details.'
}
if ($readme -notmatch '--target agent-skills --global' -or $readme -notmatch 'disable-model-invocation: true' -or $readme -notmatch '\$persistent-purpose-review') {
    throw 'Package README does not preserve the install and explicit-only contract.'
}
if ($readme -notmatch '0\.7\.0' -or $readme -notmatch 'protocol v5' -or $readme -notmatch 'REVIEW_BUDGET_EXHAUSTED' -or $readme -notmatch 'budgetGrant' -or $readme -notmatch 'NOT_RUN' -or $readme -notmatch 'HOLD') {
    throw 'Package README does not state the version, budget exhaustion flow, and qualification boundary.'
}
if ($readme -notmatch 'Grok Buildのheadless実行' -or
    $readme -notmatch '同じprompt turn' -or
    $readme -notmatch '1回の`status --run`を1回の前景terminal tool call' -or
    $readme -notmatch '15分のloopを1回のshell commandへ入れず' -or
    $readme -notmatch '15秒以下の独立した前景wait call' -or
    $readme -notmatch 'callがtimeoutまたはbackground化した場合' -or
    $readme -notmatch 'status callの開始前と完了後にdeadlineを比較' -or
    $readme -notmatch '15分' -or
    $readme -notmatch 'FINDINGS.*terminal: false' -or
    $readme -notmatch 'monitor`登録とturn終了に待機を委ねません') {
    throw 'Package README does not explain Grok headless polling and nonterminal FINDINGS handling.'
}
if ($readme -notmatch 'repository外の作業directory' -or $readme -notmatch '完全なcapability isolationとして扱いません' -or
    $readme -notmatch 'より強い制限設定を維持します') {
    throw 'Package README does not state the relaxed Codex role boundary and preserved Copilot restriction.'
}
if ($readme -notmatch 'Grok Build headless短時間分割polling検証' -or
    $shortPollEvidence -notmatch '66\.409秒' -or
    $shortPollEvidence -notmatch '実providerの追加確認' -or
    $shortPollEvidence -notmatch 'configured provider: Codex' -or
    $shortPollEvidence -notmatch 'b4326f23-487b-4119-82ac-e6e9f4e55c2d' -or
    $shortPollEvidence -notmatch 'statusとwaitは別々のterminal call' -or
    $shortPollEvidence -notmatch 'monitor`?、?long-running background task' -or
    $shortPollEvidence -notmatch 'FINDINGS / terminal:false' -or
    $shortPollEvidence -notmatch '45秒') {
    throw 'Package docs do not preserve the Grok headless short-poll runtime evidence.'
}
if ($readme -notmatch '`COMPLETE`はそのreviewの完了であり、proposalや承認済み設計baselineの承認ではありません' -or
    $readme -notmatch '最新の完了runを指す`previousRunId`' -or
    $readme -notmatch '実際の承認がなければ前のbaseline（nullならnull）を維持し' -or
    $readme -notmatch '同じ承認を再度求めません') {
    throw 'Package README must explain COMPLETE lineage and approved-baseline provenance.'
}
if ($readme -notmatch 'Solution Shape' -or
    $readme -notmatch 'proposal\.body' -or
    $readme -notmatch 'evidence' -or
    $readme -notmatch '添付は任意です' -or
    $readme -notmatch 'findingやblockerにしません' -or
    $readme -notmatch '`approvedDesign`へ自動昇格せず') {
    throw 'Package README must document optional Solution Shape integration, non-mandatory review contract, and non-promotion to approvedDesign.'
}
if ($safetyEvidence -notmatch '当時のRunnerはCodexをfail closedにした' -or
    $safetyEvidence -notmatch '2026-10-29 Issue #150方針更新後のCodex実行境界' -or
    $safetyEvidence -notmatch '2026-11-01 Issue #152 runtime契約とbest-effort guardrailの整理' -or
    $safetyEvidence -notmatch '同じCodex session' -or
    $safetyEvidence -notmatch 'function_call.*function_call_output.*0件' -or
    $safetyEvidence -notmatch 'functions.*collaboration.*追加tool' -or
    $safetyEvidence -notmatch 'Copilot.*zero-tool実測') {
    throw 'Provider evidence must distinguish the historical Codex rejection, later bounded run, Issue #152 guardrail boundary, residual host tools, and preserved Copilot proof.'
}
if ($readme -match '(?im)^\s*(?:Grok|grok)\s*:' -or $readme -match 'grok --|0\.4\.0|protocol v3|--context') {
    throw 'Package README contains a removed provider invocation or protocol behavior.'
}
if ($contract.runtimeBoundary -notmatch '0\.7\.0以上 / protocol v5') {
    throw 'Agent Plugin contract does not identify the external Runner 0.7.0 / protocol v5 boundary.'
}
if ($qualification.assessments[0].status -cne 'NOT_RUN' -or $qualification.assessments[0].evidenceMode -cne 'NONE' -or
    $qualification.assessments[1].status -cne 'HOLD' -or $qualification.assessments[1].evidenceMode -cne 'PARTIAL' -or
    $qualification.assessments[0].evidenceRefs.Count -ne 0 -or
    $qualification.assessments[1].evidenceRefs -notcontains 'tests/PurposeReviewRunner.Tests/purpose-review-results/2026-10-28-purpose-design-evaluation.md') {
    throw 'Qualification must remain APM NOT_RUN and direct deployment HOLD with the bounded live-evaluation evidence.'
}
if ($qualification.assessments[0].reason -notmatch '実モデル評価は未実施' -or
    $qualification.assessments[1].reason -notmatch '限定的な実モデル評価を実施したが') {
    throw 'Qualification reason must distinguish unrun APM qualification from bounded live evaluation.'
}

Write-Output 'Persistent Purpose Review package validation: PASS'
