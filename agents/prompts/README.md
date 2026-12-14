# prompts/

Prompts that can be handed to an agent as-is, one file per recurring task. Each is
self-contained: an agent with only the file and the repo should finish without
asking a question. Include the inputs, the acceptance check, and the files the
agent may touch. Prompts are written from a role's point of view
(`agents/roles/`) and name the skill they expect the agent to load.

## Catalog

| Prompt | Role | Purpose |
| --- | --- | --- |
| [`task-brief.md`](./task-brief.md) | Captain | Template: scope, declared paths, slices with acceptance commands, human gates, limits |
| [`build-report.md`](./build-report.md) | Builder | Template: verdict, what changed, commands with exit status, what was not run, artifact path |
| [`test-report.md`](./test-report.md) | Gauntlet | Template: verdict, commands with exit status, what was not run, artifact path |
| [`review.md`](./review.md) | Inspector | Template: verdict, findings, commands with exit status, what was not run, artifact path |
| [`acceptance-report.md`](./acceptance-report.md) | Scout | Template: Ready / Blocked / Incomplete mapped to PASS / FAIL / BLOCKED, environment, steps, artifact path |
| [`assembly-log.md`](./assembly-log.md) | any | Template: one row per role — artifact, command, exit status, verdict — at `.crew/tasks/<task>/assembly.md` |

Every report — build, test, review and acceptance — carries the four slots
`scripts/check-handoff.sh` reads ([`docs/guardrails.md`](../../docs/guardrails.md)
§6): `Verdict:`, `exit=<n>`, `Not run:`, and the artifact path under
`.crew/tasks/<task>/`. The assembly log is a record of who acted, not a report:
the check does not read it.
