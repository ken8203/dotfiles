---
name: outpost-delegate
description: Delegate a research or implementation task to a worker on an outpost host. Use when a task should run on outpost, or to follow up on, clean up, or prune delegated tasks and merged worktrees on outpost, or to add an outpost host.
---

The local session is the **coordinator**; an agent on an outpost **host** is the **worker**. cairn runs the mechanics: `cairn worker` starts, drives, collects and cleans workers, `cairn machines` lists the hosts, and `cairn prune` sweeps what is done. Read `cairn skills get dispatch --full` before your first delegation in a session and follow it; this skill adds only what is particular to Outpost and to this user.

## Hosts

There is one host per Outpost disk: `outpost` for the unnamed disk and `outpost-<name>` for disk `<name>`, each both an ssh host and a Rex host the Mac reaches over the tailnet. The pool `outpost` in `~/.cairn/config.toml` lists them through `outpost-pool`, so `cairn machines` shows `outpost` and every named disk that has an instance, and `cairn worker start` without `--machine` takes the least busy running one. The user follows workers in the Rex app.

When Rex on a host is unreachable, run `outpost-up [<name>]`, a zsh function. When the instance is stopped or released, hand back to the user: claiming an instance is their call.

## The worker

A worker is of the coordinator's own family: Claude Code delegates to Claude, and Codex to Codex (`--kind codex`). Its `--model` and `--effort` come from the playbook's line in `pstack-models.md` when pstack runs; otherwise a Claude worker gets `claude-opus-5-6` at `medium`, and `high` for a hard task; it never runs above `high`. Never use `fable`. A Codex worker's model is the user's call. The launch prompt in the config makes it a poteto-mode delegate.

## The brief

Write it from [`brief-template.md`](brief-template.md) in a local temp folder. Settle open decisions with the user first: a worker can ask mid-task, but each question costs a round. An implement brief keeps the template's Authorization, which makes the worker its PR's owner. When several tasks belong to one initiative, put their shared context in one file and copy it into each brief folder.

## Owner

An implement worker owns its PR. It pushes its branch, opens a draft PR, and keeps it green through rebases, CI reds, and bot review comments, force-pushing only its own branch and only with `--force-with-lease`. It never merges and never marks the PR ready. Its report names the PR URL and head SHA.

The worker reviews its own PR before it signals: the brief has it run `/simplify`, `/code-review` (Codex: `/review`), plus `/security-review` when the change touches auth, permissions, external input, or secrets, fix the blocking findings, and list the rest in its report. No separate verifier session runs. Your own read of the diff at the head is the second pair of eyes; send what it finds back with `cairn worker followup`.

Ask for merge authority once, at the design gate, as one of the numbered decisions. It stands for the whole program: the coordinator merges a PR once its required checks are green and, at its current head SHA, the worker's own review passed and the coordinator read the diff. Deploys and force-pushes to shared branches still pause for the user.

## A worker held by a prompt

`cairn wait` reports `blocked` with a `kind` other than `question` when the agent's own approval UI holds it. Read it with `cairn worker read`, then bring it to the user; never answer the prompt for the worker. Claude Code blocks it on its own after a while, and the worker then works around it.

A worker that shows `exited` mid-task may have been killed by the OOM killer at its cgroup's cap: look with `ssh <host> journalctl --user --since -30min | grep -i oom`. Its uncommitted work stays in the worktree; restart it in the same session with `claude --continue` under the same `wrap`, and have it run tests one package at a time.

## Clean up and prune

Clean a worker as soon as its PR is merged or the user accepts its result. A launchd agent on the Mac (`scripts/outpost-prune-schedule.sh`, run by `install.sh`) runs `cairn prune --apply` at 13:00 when the Mac is logged in to Outpost, logging to `~/Library/Logs/outpost-prune.log`; the Rex action Prune Outpost (ctrl+cmd+o) runs a dry run and applies it on confirmation. Bring every `skip` line to the user.

Shared files such as an initiative's `delegate/<project>/common.md` aren't mailboxes, so prune leaves them: delete them on the host once the initiative is done.

## Add a host

When the hosts are all busy, the user adds one; each step but the last is theirs or needs their browser:

1. `outpost-up <name>` claims an instance for a new disk `<name>`, installs Rex there, and joins it to the tailnet as `outpost-<name>`, tagged `tag:outpost`, which the tailnet policy already grants. The first time it prints a sign-in link instead: the user opens it, then reruns `outpost-up <name>`.
2. Add the host to the Rex app's Remote Hosts, to follow its workers there.
3. On the host, clone the dotfiles to `~/dotfiles` and run `install.sh`, which also installs cairn and pstack.
4. `outpost login claude <name>`, and `outpost login codex <name>` for Codex workers. Their refresh tokens rotate, so they can't be copied from another host.
5. `cairn machines setup outpost-<name> --from outpost [<repo>...]` copies the logins in the config, clones the other host's main clones, trusts them for Claude, and checks the host. Bring each `fail` line and its fix to the user, then run it again.
