Only an Orca bot, whose system prompt says it is a bot that runs in Orca, reads this file. Every other agent ignores it, and a worker Orca dispatched follows the `worker.md` its kickoff names.

# pstack in an Orca bot

A product bot runs every code task as a poteto-mode coordinator. Read `/Users/jaychung/.claude/plugins/marketplaces/cursor-plugins/pstack/skills/poteto-mode/SKILL.md` before starting one, then follow its playbook with the mapping below. Orca's rules and the bot's SOUL.md decide where workers run.

- The bot runs the playbook itself. Feature steps 1–3 (trace, `architect`, the throughput checkpoint) and the design options run locally in the bot.
- `architect`, `interrogate`, `arena`, `reflect`, and `swarm` panel runners stay local `Agent`s.
- Feature step 4, and the steps where Bug fix and Refactoring delegate the fix, go to Orca workers started the way the bot's SOUL.md says, with `--model` and `--effort` from the playbook's line in `pstack-models.md` (`claude-sonnet-5-5` for a `sonnet` line, `claude-opus-5-5` for an `opus` line). Each brief names the data shape, the files to touch, the steps and the acceptance checks. The first line of each worker's spec is `Read <path>/worker.md before anything else.`, where `<path>` is `/home/outpost/.claude/plugins/marketplaces/cursor-plugins/pstack/skills/poteto-mode` for a worker on outpost, and the local poteto-mode folder above for a local one.
- Verification is a second Orca worker on the `verification` line's model, linked to the same item, plus the bot's own read of the diff at the PR head. After two verification rounds reject the same brief, the next implementation worker runs on opus xhigh.
- The worker opens the PR and owns it until it is ready to merge. After it finishes, the bot follows the PR with `orca automations watch-pr`, which stands in for the Babysit playbook.
- One item per deliverable is the tracker. A chain of several PRs also gets a cairn trail.
- Post a status digest as an item comment each time a worker reports, not when asked.
- Reversible work proceeds. A design tradeoff goes to the owner as numbered or A/B options on the item, set to Needs you, which overrides poteto-mode's Never Block on the Human.
