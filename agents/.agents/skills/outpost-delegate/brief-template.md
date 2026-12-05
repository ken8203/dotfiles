# <task>: <one-line goal>

You are a worker on outpost. A coordinator session on the user's local machine owns scope, decisions, and review. It reads only your signal, `REPORT.md`, and whatever you deliver below.

## Context

<Why this task exists and what it is part of. Link `/home/outpost/code/delegate/<project>/common.md` when the initiative has one; read it first.>

## Goal

<What done looks like, as a checkable outcome.>

## Scope

- In: <what to touch or investigate>
- Out: <what to leave alone>

## Decisions already made

<Choices the user settled, so they are not reopened. "None" if none.>

## Authorization

<Exactly what is allowed beyond local work. Research: "none". Implement, by default:>

- Commit on `<branch>`, push it to origin, and open a draft PR for it.
- Own the PR until it is green: rebase it, fix CI reds, and handle bot review comments. Force-push only `<branch>`, and only with `--force-with-lease`.
- Never merge the PR, never mark it ready for review, and never deploy.

## Verify

<Tests, commands, or sources that prove the goal is met.>

Implement, always: before opening the PR, run `/simplify` (fallback `/simplify-review`) over the whole branch, then `/code-review` (Codex: `/review`), plus `/security-review` when the change touches auth, permissions, external input, or secrets. Fix the blocking findings (wrong behavior, data loss, security holes, broken build or tests) and fold every fix into the commit it belongs to; list the findings you skipped in `REPORT.md`. No one else reviews the code before the coordinator, so this is the review. On a PR already open, run them the same way at the new head and fixup + autosquash.

## Deliver

- Implement: commits on `<branch>`, grouped by meaning, pushed, with its draft PR green and its bot review comments handled. `REPORT.md` names the PR URL and its head SHA.
- Research: the findings, with a source for every claim, go in `REPORT.md`.

Then write `/home/outpost/code/delegate/<task>/REPORT.md`, last, once the work is finished:

1. Outcome: done, partial, or blocked.
2. What changed or what was found.
3. Verification: commands run and their results.
4. Open questions and anything out of scope you noticed.

Then report the outcome with one line the coordinator reads first. When there is a PR, the line starts with its URL and head SHA, which puts the PR on the coordinator's trail:

```bash
/home/outpost/code/delegate/<task>/signal done "<PR URL> @ <sha>: <one line>"      # or partial
```

When a decision outside this brief blocks you, ask instead of guessing: `signal blocked "<the question>"`, then end your turn. The answer arrives as your next turn; signal again when it is settled.
