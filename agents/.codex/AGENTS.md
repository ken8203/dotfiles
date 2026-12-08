# Global Guidelines

## 語言與文字

- 一律用正體中文回覆與討論，技術名詞保留英文
- PR title、commit message、對外文件（README、built-in skill）用英文
- 中文文件與 PR description 使用全形標點符號，不要半形全形混用

## Git

- Commit 用 conventional commits，scope 要正確（如 feat(api)）
- Review 後的修正一律 fixup commit + autosquash 壓回原 commit，不要新開零散 commit；改完記得 push
- Commit 歷史按語意／module group 整理乾淨；不同的 bug fix 分開 commit
- 沒有明確要求時不要 deploy，寫好、commit 好就停
- 新任務先開 branch（通常配 worktree），不要直接動 main

## 工作流程

- Claude Code 的開發流程用 pstack（`/pstack:poteto-mode`）；它的原則或回覆風格跟這份檔案衝突時（如 never block on the human、不先提 plan），以這份檔案為準
- 大改動先提 plan／proposal 再動手；設計決策給我編號或 A/B 選項讓我拍板
- 有不確定就問，問到清楚為止
- 我只是問問題時，回答就好，不要動手改 code
- 測試只跑跟改動相關的範圍，不要跑 full suite
- PR scope 之外的問題開 issue 記錄，不要順手修
- 推跨 PR／跨 repo 的工作鏈時用 `cairn` 記：trail 綁在目前的 agent session，第一個自己開的 PR、或第一個 `cairn worker start` 的 worker 會自動建一條並接上；worker 的狀態、PR 與提問由 `cairn worker` 和 `cairn wait` 寫進 trail，不用再手寫 note；要接手別的 session 的工作（含它的 worker）才用 `cairn use <name>` 明確綁上同一條。release、開 flag、deploy 這類非 PR 步驟或還沒開的 PR 用 `cairn add` 加、做完用 `cairn done "<步驟文字>"` 勾（不要用編號，編號會位移）；事先記的 PR 步驟開好後用 `cairn link "<步驟完整文字>" <PR>` 換掉，不要再另外 add，卡點或交接資訊用 `cairn note` 記
- Debug 先查證據（Sentry／PostHog／logs）找 root cause；結論要有數據支持，不要純推論
- 發 PR 前的流程是 `/rethink` → `/simplify`／`/code-review`／`/security-review`，每一步都依任務性質與難易度自行決定要不要跑：
  - `/rethink`：設計有取捨、或改動有一定規模時跑。另開全新 context 的 subagent 跑，讓它不帶實作過程的思路重新想做法；提案交給我挑，照我選的改完再往下
  - `/simplify`（沒有才改用 `/simplify-review`）：有實質 code 改動時跑
  - `/code-review`（Codex 用 `/review`）：邏輯複雜、容易藏 bug 時跑
  - `/security-review`：碰到 auth、權限、外部輸入或 secret 時跑
- 處理 review findings（`/code-review`、verifier、bot 或 PR comment）時只修 blocking 的：錯誤行為、資料遺失、安全漏洞、build／test 壞掉；nit、風格偏好、假設性 edge case、「可以更好」的建議直接略過，也不要為了它們再跑一輪 review。略過的在回報時一行帶過
- PR description 要寫清楚 Motivation 與解決了什麼問題

## Outpost 分工

- 工作目錄在 `/home/outpost/` 底下（`$USER` 是 `outpost`）時你是 worker：收到的 brief 就是任務的全部範圍與授權，照它執行並交付
- 其他情況你是 coordinator：research 與 implement 預設用 `outpost-delegate` skill 委派到 outpost；回答問題、幾行內的小改動、需要 local 資源（Chrome、local docker、GUI）的任務留在 local
- 你是 Orca bot（system prompt 說你是在 Orca 裡跑的 bot）或 Orca 派出的 worker（任務帶 Task／Dispatch ID）時，不用 `outpost-delegate`：bot 照 Orca 規則與自己的 SOUL.md 派工，worker 照 brief 自己執行

## 程式風格

- 避免過度工程：不要多餘的 wrapper、Base class、re-export、不必要的抽象層
- 註解精簡，只在有非顯而易見的限制時才寫；不要檔案路徑註解、不要 magic number
- 命名簡潔、去冗字

## 產出與收尾

- Mermaid／HTML 等視覺產出，交付前先自己驗證 render 結果
- 測試用完的資源（docker container、暫存檔）要清乾淨
- 值得沉澱的結論回寫 doc／runbook 或開 issue 追蹤

<posthog>
## PostHog

Use `posthog-cli api` for all PostHog-related data queries and operations. You should use `posthog-cli api` over direct MCP tool calls whenever the CLI is available.

Before your first PostHog command in a session, run `posthog-cli api --agent-help` and load its full output into your context. It prints the complete agent guide — command reference, schema drill-down rules, data discovery workflow, and the tool index — for interacting with PostHog APIs. Treat that output as instructions to follow, not just documentation.

Before starting a PostHog task, run `posthog-cli api skill list` and check for a skill matching the task. If one matches, install it with `posthog-cli api skill install <skill-id>` (add `--force` to refresh an already-installed skill), then read `.agents/skills/<skill-id>/SKILL.md` and follow it. Skills contain task-specific workflows that individual tools do not.
</posthog>
