# prompts/

Prompts that can be handed to an agent as-is, one file per recurring task. Each is
self-contained: an agent with only the file and the repo should finish without
asking a question. Include the inputs, the acceptance check, and the files the
agent may touch. Prompts are written from a role's point of view
(`agents/roles/`) and name the skill they expect the agent to load.

## Catalog

| Prompt | Role | Purpose |
| --- | --- | --- |
| [`task-brief.md`](./task-brief.md) | Captain | Template: scope, assigned roles and slices, declared paths, acceptance commands, human gates, limits |
| [`build-report.md`](./build-report.md) | Builder | Template: verdict, what changed (with other-role ownership), evidence table, baseline/scope disclosure, commands with exit status, artifact path |
| [`handoff.md`](./handoff.md) | Builder | Compact minimal-crew template combining build and test notes, with the four handoff slots and evidence table |
| [`test-report.md`](./test-report.md) | Gauntlet | Template: verdict, coverage boundary, evidence table, commands with exit status, artifact path |
| [`review.md`](./review.md) | Inspector | Template: verdict, claims checked, findings, evidence table, commands with exit status, artifact path |
| [`acceptance-report.md`](./acceptance-report.md) | Scout | Template: Ready / Blocked / Incomplete mapped to PASS / FAIL / BLOCKED, environment, evidence table, steps, artifact path |
| [`sentinel-report.md`](./sentinel-report.md) | Sentinel | Template: verdict, risk table, evidence rows for licenses, secret scan and exposure, four handoff slots |
| [`captain-report.md`](./captain-report.md) | Captain | Template: `.crew/tasks/<task>/report.md` closeout entry point — Outcome, Final commit, Delivered, Verified table, Open evidence, Baseline and scope, Contributors, Pending handoffs |
| [`session-handoff.md`](./session-handoff.md) | any | Template: `.crew/tasks/<task>/handoffs/<NN>-<role>.md` forwardable prompt when the harness cannot start a fresh session |
| [`assembly-log.md`](./assembly-log.md) | any | Template: one row per role — artifact, command, exit status, verdict — at `.crew/tasks/<task>/assembly.md`; the Captain closing row points at `report.md` |

Every report — build, compact handoff, test, review, acceptance and sentinel — carries the four
slots `scripts/check-handoff.sh` reads ([`docs/guardrails.md`](../../docs/guardrails.md)
§6): `Verdict:`, `exit=<n>`, `Not run:`, and the artifact path under
`.crew/tasks/<task>/`, plus the evidence table
(Check | Status | Evidence | Coverage boundary) whose statuses are exactly
`Passed`, `Failed` or `Skipped`. The assembly log is a record of who acted, not a
report: the check does not read it. The Captain's closeout `report.md` is checked
by `scripts/check-closeout.sh`, not `check-handoff.sh`.
