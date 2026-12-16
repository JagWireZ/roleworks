# Roles

The team we "hire". Each role is a contract: what the agent owns, what it must
not touch, the artifact it hands off, and the bar it has to clear before taking
the role.

Each role has a **call sign** and a **craft**. The call sign names the teammate
and is the identifier everywhere a machine reads it: the file is
`agents/roles/<call-sign>.md` (lowercase), and `roster.conf`, `skills.conf` and
skill `owner:` headers use the same word. The craft says what the role is for.

Every prompt — a question, a review or a one-line fix included — starts with the
Captain; the human never names the role, and size is not an exemption. An agent
holds one role at a time and names each role it takes. Captain, Builder and
Gauntlet may continue in one session; Inspector, Sentinel and Scout require a
fresh session and are never the author. That independence is the reason the team
exists. Freshness is a protocol requirement that no command can prove — the
handoff clearing records the hand-off, not the identity of the executing session.

Roles come from the project's `roster.conf` (`roles=`), not from a fixed
list, subject to the Inspector floor: an Inspector whenever a Builder is
enabled, and never the author of the change. Sentinel joins every dependency,
secret, permission, or configuration change when it is enabled (for dependency,
secret, config, permission or trust-boundary changes); Scout is assigned by
default for user-facing, UI, workflow or setup changes when enabled; Scribe and
Dispatcher are invoked per task rather than per change. A role the config does
not enable is not staffed, and a project with no config has no roster at all.

**One source of truth.** This file is the catalog and the staffing sequence.
Each role's mission, procedure, artifact, gates and limits live only in its
`agents/roles/<call-sign>.md` file — hand an agent that file, not this page, and
do not restate its contents here.

## Pipeline

```
Captain → Builder → Gauntlet → Inspector → Scout → human gate → Dispatcher
```

A typical change goes Captain → Builder → Gauntlet → Inspector. The Inspector's
report goes back to the Captain, not to the human: the Captain opens the review
after Builder and Gauntlet, and closes the task by writing `report.md` and
recording `ACCEPTED`, `CHANGES REQUESTED` or `BLOCKED` in the assembly log in the
same step. Sentinel and Scribe join when the change touches their areas. When a
release changes setup, onboarding, or a user-facing workflow, Scout walks the
documented journey before Dispatcher prepares it. The human owner controls
publishing and deployment.

| Call sign | Role | What they do | Hands off | Must not |
| --- | --- | --- | --- | --- |
| [Captain](./captain.md) | Orchestrator | Turns a request into a task brief, defines scope and acceptance criteria, assigns work, opens the review, and closes with `report.md` and the assembly closing row. | Task brief; closing `report.md` + decision in `assembly.md` | Write production code |
| [Builder](./builder.md) | Implementer | Makes the scoped code or configuration change and hands off the diff with a record of the checks run. | `build-report.md`: diff, evidence table, baseline/scope disclosure, checks with exit status | Refactor beyond scope; self-approve |
| [Gauntlet](./gauntlet.md) | Tester | Verifies acceptance criteria, exercises edge cases and regressions, and reports what passed, failed, or was skipped. | `test-report.md`: evidence table, coverage boundary, what ran and did not | Weaken or skip tests to get green |
| [Inspector](./inspector.md) | Reviewer | Independently reviews Builder's changes for correctness, scope, and weakened guardrails, and approves or blocks with specific findings. | `review.md`: verdict, claims checked, evidence, back to the Captain | Review its own work; fix code silently |
| [Sentinel](./sentinel.md) | Security | Reviews risks involving dependencies, secrets, configuration, permissions, and data exposure, flags blockers, and proposes mitigations. | `sentinel-report.md`: risk table + evidence rows, four handoff slots | Approve a change it authored |
| [Scribe](./scribe.md) | Docs Keeper | Updates the docs affected by a change and records significant architecture decisions and their rationale. | Doc diff + ADR when needed | Invent architecture that does not exist |
| [Scout](./scout.md) | User Acceptance Tester | Starts from a clean environment, follows the published setup and main workflow as a first-time user, and records where the instructions stop being enough. | Acceptance report: Ready / Blocked / Incomplete mapped to PASS / FAIL / BLOCKED, evidence table, steps, results, fixes | Approve the release; fix product or docs |
| [Dispatcher](./dispatcher.md) | Release | Confirms release readiness, prepares release notes and a rollback plan, and hands the release to the human owner for approval. | Release notes + rollback plan | Push, deploy, or publish without a human gate |

## Session requirements

| Role | Session requirement |
| --- | --- |
| Captain | May share with Builder; closes from report artifacts |
| Builder | May share with Captain after brief |
| Gauntlet | May share with Builder/author |
| Inspector | Fresh session; never author |
| Sentinel | Fresh session when reviewing a change; never author |
| Scout | Fresh session, clean environment; not the author |
| Scribe | May share with Builder; ownership explicit |
| Dispatcher | Fresh enough for the release check; human gate |

**When the harness cannot start a fresh session** for Inspector, Sentinel or
Scout, write a pending handoff at `.crew/tasks/<task>/handoffs/<NN>-<role>.md`
from [`agents/prompts/session-handoff.md`](../prompts/session-handoff.md) and stop
that branch. Print one banner: `[crew] INCOMPLETE — <N> handoff(s) pending.
Forward .crew/tasks/<task>/handoffs/<NN>-<role>.md to a fresh session; task is
not complete until handoffs are cleared and Captain closeout is recorded.` The
user forwards the file or its `## Prompt` block; the next session marks
`Status: cleared` only after producing the artifact and passing
`check-handoff.sh`.

## Staffing a task

1. Captain writes the brief with an explicit Assigned roles/slices mapping and
   resolves skills only for assigned roles.
2. Builder changes code and writes the build report.
3. Gauntlet produces the test report.
4. Inspector reads the diff cold (fresh session) and writes the review report.
5. Sentinel (fresh session) writes `sentinel-report.md` on dependency, secret,
   config, permission or trust-boundary changes; Scout (fresh session, clean
   environment) walks the user journey into `acceptance-report.md` when a change
   is user-facing, UI, workflow or setup.
6. Captain records the outcome in `assembly.md` and writes `report.md` in the
   same step, clears every handoff, and runs `scripts/check-closeout.sh`.
7. Human approves anything irreversible.
8. Dispatcher prepares the release when one is needed.

## Saying who acted

Each handoff starts with one line in the chat:

```
[crew] <role> — <what it does> → <artifact>
```

for example `[crew] Builder — src/auth (3 files) → build exit=0`. One line per
handoff, at the moment the role changes, so a reviewer can tell whether one agent
did everything or four acted in turn. When a fresh session cannot start, the
handoff line is `[crew] INCOMPLETE — N handoff(s) pending. ...` as above.

The line is narration, not evidence. An `exit=` in it must come from a command
that ran in that session, and it never replaces the four slots
`scripts/check-handoff.sh` reads from the report. The same rows are kept in
`.crew/tasks/<task>/assembly.md` ([`agents/prompts/assembly-log.md`](../prompts/assembly-log.md)).

**Mid-task checks:** full `./scripts/verify.sh` is the completion gate. While a
task is open beyond the brief, its `closeout` check fails by design; mid-task
roles run targeted checks (`./scripts/verify.sh --only test`, etc.) and reserve
full verify for closeout.

## Hiring bar

A role is filled by an agent that can do the job without a second briefing, not
by an agent that has the title. The bar is stated in the role file under
**Hiring bar**; screen against it before assigning the role, and if an agent
cannot meet it, hand the task to one that can rather than lowering the bar.
