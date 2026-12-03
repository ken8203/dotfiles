# pstack model configuration. One line per role. Delete a line to fall back to the skill default.
# `inherit-parent` or `auto` as a value: the role runs on the parent chat model (omit Task `model`). Alias entries in a panel list still count toward its fan-out.
# defaults: 2
# budget: large (xhigh)
feature, refactoring: sonnet xhigh
bug-fix: sonnet xhigh
perf-issue: sonnet xhigh
hillclimb: sonnet xhigh
judgment and prose: opus xhigh
hardest tasks: opus max
reflect tooling: opus high
reflect judgment, divergent, synthesizer: opus xhigh
arena runners: opus xhigh, opus high, inherit-parent
arena cross-judge pool: opus xhigh, opus high, inherit-parent
swarm workers: sonnet high
# Implementation runs on Sonnet; planning, panels and judgment stay on Opus. The coordinator writes each implementation brief with the data shape, the files to touch, the steps and the acceptance checks.
# verification overrides the skill's rule that verification runs on the swarm workers model, so a different model reviews the implementer's work.
verification: opus high
# After two verification rounds reject the same brief, the next implementation round runs on opus xhigh.
architect runners: opus xhigh, opus high, inherit-parent
interrogate reviewers: opus xhigh, opus high, inherit-parent
