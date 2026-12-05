---
name: outpost-delegate
description: Delegate a research or implementation task to a worker on outpost. Use when a task should run on outpost, or to follow up on, clean up, or prune delegated tasks and merged worktrees on outpost.
---

The local session is the **coordinator**; an agent on outpost is the **worker**. Each worker is a Rex session `<task>` on outpost's Rex server, the Rex host `outpost`, which the Mac reaches over the tailnet. The user follows workers there in the Rex app, where a worker's signal shows on its session. When Rex on outpost is unreachable, run `outpost-up`, a zsh function; if the instance itself is stopped or released, hand back to the user, since claiming an instance is their call.

The worker tells the coordinator where it stands with **signals**: Rex program status records it writes to its own terminal with `signal` (`done`, `partial`, or `blocked` with a question). The coordinator learns of them through one `cairn wait`, not by reading files.

Workers belong to the coordinator's **cairn trail**: `start` puts each on the trail as a `worker outpost/<task>` step, which `cairn`, its panel and statusline show live, and starts a trail named after the task when the session is on none. The trail's worker steps are the only list of a coordinator's workers, so any session that runs `cairn use <trail>` takes them over: it waits on, replies to, and cleans them. `reply` notes the answer on the trail, and `clean` ticks the worker's step.

Files carry content: every task has a **mailbox** on outpost holding the brief going out and the report coming back. Code travels over git: `outpost:<path>` is a normal ssh remote.

[`scripts/delegate`](scripts/delegate) runs the mechanical steps. Run it instead of its parts. On failure it names the stage it stopped at.

A new task runs steps 1–5 in order; an existing task jumps to [Follow-up round](#follow-up-round) or [Clean up](#clean-up).

## Layout on outpost

```
/home/outpost/code/
  <repo>/                        main clone; worker cwd for research on that repo
  <repo>.<task>/                 implement worktree, worker cwd
  delegate/<task>/               mailbox; worker cwd only for research tied to no repo
    brief.md                     coordinator → worker
    review-<n>.md                coordinator → worker, follow-up rounds
    REPORT.md                    worker → coordinator
    signal                       the worker's way to report its outcome
    .task.json                   the script's record of repo, clone, branch, base, and worker
  delegate/<project>/common.md   optional context shared by one initiative's tasks
```

The worker runs inside the repo it works on, so it picks up that repo's instructions, skills, and Hindsight bank; the mailbox only carries files. Every worker cwd needs folder trust, kept per git repo: the mailbox inherits it from `~/code`, but a clone never does, and its worktrees take it from the clone. So each repo's main clone is set up once by the user, never by the script: `gh repo clone <owner>/<repo> ~/code/<repo>` on outpost, then run `claude` there and accept the trust prompt. The script's default clone is `~/code/<repo>`; pass `--clone` for one that lives elsewhere.

`<task>` is one slug reused as the mailbox and the worker's Rex session, so it matches `[a-z][a-z0-9_-]{0,31}` and names no existing mailbox, since mailboxes outlive their tasks by 14 days. The script refuses both.

A failed stage can still have applied, so inspect remote state before rerunning it.

## 1. Pick the worker

A worker is of the coordinator's own family: Claude Code delegates to Claude, and Codex to Codex. `start` takes `--kind` from Claude Code's environment; a Codex coordinator passes `--kind codex`. A Claude worker defaults to `opus` (`claude-opus-5-5`) at `medium`. A hard task gets `high`, and the hardest get `xhigh`. Never use `fable`, which costs too much. A Codex worker's model is the user's call. The coordinator keeps its own higher effort for planning and review.

## 2. Write the brief

Draft `brief.md` in a local temp directory from [`brief-template.md`](brief-template.md). Settle open decisions with the user first: a worker can ask mid-task, but each question costs a round. An implement brief keeps the template's Authorization, which makes the worker its PR's owner ([Owner](#owner)). Done when every section is filled and Deliver names the exact branch or file coming back.

When several tasks belong to one initiative, write their shared context and decisions once in `delegate/<project>/common.md` and point each brief at it.

## 3. Start

```bash
scripts/delegate start <task> --brief <local-dir> --model <model> --effort <effort> [--kind claude|codex] \
  [--repo <local-repo> [--clone <clone>] [--branch <branch> [--base <base>]]]
```

Join the work's trail first (`cairn use <name>`) when one exists; otherwise the task's name becomes the trail's. `--branch` makes it an implement task on a worktree of the clone, based on `<base>` (default: `HEAD` of `<local-repo>`); `--repo` alone is research in the clone; neither is research in the mailbox. When pstack is installed on outpost, the launch prompt makes the worker a poteto-mode delegate and gives it the absolute path of the newest `poteto-mode/SKILL.md` there, which a Codex worker can read too. Done when it prints a `status`, normally `"working"`.

Failed at `check` with no main clone or an untrusted one: hand the one-time setup above to the user. Reported no state within 30s: the worker is held at startup; look with `scripts/delegate read <task>` and bring it to the user. Rex unreachable: run `outpost-up`.

## 4. Wait

```bash
cairn wait [--for <seconds>]
```

`cairn wait` covers every unticked worker step on this session's trail, including ones added after it started. In Claude Code, run it with `run_in_background`, so the coordinator is woken on the first outcome and stays free to delegate more; once it is handled, run it again while any worker step is unticked. It keeps looking while Rex is unreachable, and fails at once when no worker step is left.

It prints each outcome once, as one JSON line such as `{"worker":"outpost/fix-login","host":"outpost","name":"fix-login","status":"done","message":"https://github.com/acme/api/pull/12 @ 3f2a1c9: green"}`, and records it on the trail: the PR a `done` message starts with joins the trail, and a blocked worker's question becomes a note.

| `status` | When | Next |
|---|---|---|
| `done` | the worker signalled done | step 5 |
| `partial` | the worker signalled it finished only part | read `REPORT.md`'s open questions and bring them to the user |
| `blocked`, `kind` `question` | the worker signalled a question, in `message` | answer it yourself when the brief's decisions settle it, else bring it to the user; send the answer with `reply` |
| `blocked`, other `kind` | the agent's own approval UI has held it for 30 seconds | read it and bring it to the user |
| `error`, `exited`, `gone` | the agent errored, quit or crashed, or its session is gone | read it and decide |
| `stalled` | the agent's turn ended 15 minutes ago with no signal | read it and decide |

A worker idles while its background shells run, such as a CI watch, and wakes when they finish, so an idle worker only counts as stalled after those 15 minutes. Read any worker's screen with `scripts/delegate read <task>`.

## 5. Collect and verify

```bash
scripts/delegate collect <task> <local-dir>
```

For implement it also fetches the branch into `refs/remotes/outpost/<branch>` and prints its log and diffstat against the base.

The report is the worker's claim; the evidence is the fact. Done when:

- Implement: the report shows the worker's own review passed at the PR's current head SHA, and you read that head's diff (`gh pr diff <n>`) and it matches the report. A push moves the head and needs both again.
- Research: every conclusion the user will act on traces to a source you opened.

## Owner

An implement worker owns its PR. It pushes its branch, opens a draft PR, and keeps it green through rebases, CI reds, and bot review comments, force-pushing only its own branch and only with `--force-with-lease`. It never merges and never marks the PR ready. Its report names the PR URL and head SHA.

The worker reviews its own PR before it signals: the brief has it run `/code-review` (Codex: `/review`), plus `/security-review` when the change touches auth, permissions, external input, or secrets, fix the blocking findings, and list the rest in its report. No separate verifier session runs. Your own read of the diff at the head is the second pair of eyes; send what it finds to the owner as a [follow-up round](#follow-up-round).

Ask for merge authority once, at the design gate, as one of the numbered decisions. It stands for the whole program: the coordinator merges a PR once its required checks are green and, at its current head SHA, the worker's own review passed and the coordinator read the diff. Deploys and force-pushes to shared branches still pause for the user.

## Follow-up round

Once the worker has signalled, write `review-<n>.md` locally, then:

```bash
scripts/delegate followup <task> <path>/review-<n>.md
```

For a short answer to a `blocked` question, send it directly:

```bash
scripts/delegate reply <task> "<answer>"
```

Both clear the worker's last signal, so the next one is this round's, and submit a new turn. Continue from step 4.

## Clean up

As soon as you merge a worker's PR, or the user accepts a research result:

```bash
scripts/delegate clean <task>
```

It ticks the worker's trail step, ends the worker, and removes the worktree, keeping the mailbox for now and the main clone. It deletes the branch on outpost too once its PR is merged, since origin keeps it.

Whatever a coordinator leaves behind is swept daily: a launchd agent on the Mac (`scripts/outpost-prune-schedule.sh`, run by `install.sh`) runs `delegate prune --apply` at 13:00 when outpost is running and logged in, logging to `~/Library/Logs/outpost-prune.log`. Run it by hand, or through the Rex action Prune Outpost, to see first what it would do:

```bash
scripts/delegate prune            # dry run: one line per worktree, worker, mailbox and branch it acts on
scripts/delegate prune --apply
```

- A worktree is pruned (worker, worktree, `refs/delegate/<task>`, branch) when gh on outpost finds its branch's PR merged, it has no uncommitted changes, nothing was committed after the merge, and its worker is not `working` or `blocked`.
- A worker with no worktree is ended once its task's `REPORT.md` is a day old and it is not `working` or `blocked`.
- A mailbox is deleted once nothing in it changed for 14 days and its task has neither a worktree nor a session.
- A branch no worktree has checked out is deleted once its newest PR is merged or closed and nothing was committed on it since.

Worktrees outside `~/code` (such as Orca's), worktrees whose branch has no PR, and sessions with no mailbox are never touched. Bring anything listed as `skip` to the user.
