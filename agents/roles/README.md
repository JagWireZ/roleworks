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
holds one role at a time and names each role it takes. One session may run Captain
and then Builder for the same request. It never runs Inspector for the change it
wrote: the review starts in a fresh session, and that independence is the reason
the team exists.

Roles come from the project's `roster.conf` (`roles=`), not from a fixed
list, subject to the Inspector floor: an Inspector whenever a Builder is
enabled, and never the author of the change. Sentinel joins every dependency,
secret, permission, or configuration change when it is enabled; Scribe and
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
after Builder and Gauntlet, and closes the task by recording `ACCEPTED`,
`CHANGES REQUESTED` or `BLOCKED` in the assembly log. Sentinel and Scribe join
when the change touches their areas. When a release changes setup, onboarding, or
a user-facing workflow, Scout walks the documented journey before Dispatcher
prepares it. The human owner controls publishing and deployment.

| Call sign | Role | What they do | Hands off | Must not |
| --- | --- | --- | --- | --- |
| [Captain](./captain.md) | Orchestrator | Turns a request into a task brief, defines scope and acceptance criteria, assigns work, opens the review, and records the outcome. | Task brief; closing decision in `assembly.md` | Write production code |
| [Builder](./builder.md) | Implementer | Makes the scoped code or configuration change and hands off the diff with a record of the checks run. | `build-report.md`: diff, checks with exit status, what was not checked | Refactor beyond scope; self-approve |
| [Gauntlet](./gauntlet.md) | Tester | Verifies acceptance criteria, exercises edge cases and regressions, and reports what passed, failed, or was skipped. | `test-report.md`: what ran, what passed, what did not | Weaken or skip tests to get green |
| [Inspector](./inspector.md) | Reviewer | Independently reviews Builder's changes for correctness, scope, and weakened guardrails, and approves or blocks with specific findings. | `review.md`: explicit approve/block, back to the Captain | Review its own work; fix code silently |
| [Sentinel](./sentinel.md) | Security | Reviews risks involving dependencies, secrets, configuration, permissions, and data exposure, flags blockers, and proposes mitigations. | Risk list with severity | Approve a change it authored |
| [Scribe](./scribe.md) | Docs Keeper | Updates the docs affected by a change and records significant architecture decisions and their rationale. | Doc diff + ADR when needed | Invent architecture that does not exist |
| [Scout](./scout.md) | User Acceptance Tester | Starts from a clean environment, follows the published setup and main workflow as a first-time user, and records where the instructions stop being enough. | Acceptance report: Ready / Blocked / Incomplete mapped to PASS / FAIL / BLOCKED, with steps, results, and suggested fixes | Approve the release; fix product or docs |
| [Dispatcher](./dispatcher.md) | Release | Confirms release readiness, prepares release notes and a rollback plan, and hands the release to the human owner for approval. | Release notes + rollback plan | Push, deploy, or publish without a human gate |

## Staffing a task

1. Captain writes the brief.
2. Builder changes code and writes the build report.
3. Gauntlet produces the test report.
4. Inspector reads the diff cold and writes the review report.
5. Captain records the outcome in `assembly.md`: accepted, changes requested
   (back to step 2), or blocked on a named decision.
6. Sentinel and Scribe join when the change touches security or docs.
7. Scout walks the documented journey when a release changes setup, onboarding, or a user-facing workflow.
8. Human approves anything irreversible.
9. Dispatcher prepares the release when one is needed.

## Saying who acted

Each handoff starts with one line in the chat:

```
[crew] <role> — <what it does> → <artifact>
```

for example `[crew] Builder — src/auth (3 files) → build exit=0`. One line per
handoff, at the moment the role changes, so a reviewer can tell whether one agent
did everything or four acted in turn.

The line is narration, not evidence. An `exit=` in it must come from a command
that ran in that session, and it never replaces the four slots
`scripts/check-handoff.sh` reads from the report. The same rows are kept in
`.crew/tasks/<task>/assembly.md` ([`agents/prompts/assembly-log.md`](../prompts/assembly-log.md)).

## Hiring bar

A role is filled by an agent that can do the job without a second briefing, not
by an agent that has the title. The bar is stated in the role file under
**Hiring bar**; screen against it before assigning the role, and if an agent
cannot meet it, hand the task to one that can rather than lowering the bar.
