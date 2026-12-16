# Meet the Roleworks

Hire Roleworks into your project — a pinned `roleworks/` folder, installed
once with `scripts/hire.sh` ([how](./hiring.md)) — so each part of a change has a
clear owner. Start with Captain and describe what you want to change; Captain
writes the brief and brings in the roles the work calls for.

The roster is per project: `roster.conf` names the roles it staffs
([schema](./crew-config.md)), and each role's full contract is in
[`agents/roles/`](../agents/roles/README.md). This page is the tour, not the
contract.

## Captain · Orchestrator

![Captain wearing a navy cap and assigning work on a task board](images/captain.png)

Captain works out what success looks like: scope, acceptance criteria, and who
needs to be involved. It assigns the work, coordinates the handoffs, and closes
the task.

**Handoff** — A task brief with scope, acceptance criteria, assigned roles and
slices, and after review the closeout `report.md` plus the closing decision in
the assembly log, written in the same step.

## Builder · Implementer

![Builder using a driver to assemble a component](images/builder.png)

Builder reads the surrounding code, makes the scoped change, and runs the
relevant checks.

**Handoff** — `.crew/tasks/<task>/build-report.md`: the diff, what changed
(including files owned by another role), the evidence table with coverage
boundaries, baseline/scope disclosure, and the checks run with their exit
statuses.

## Gauntlet · Tester

![Gauntlet running a diagnostic with pass, skip, and fail indicators](images/gauntlet.png)

Gauntlet checks the change against the acceptance criteria, exercises edge cases,
and looks for regressions.

**Handoff** — `.crew/tasks/<task>/test-report.md`: the coverage boundary beside
the verdict, the evidence table, and what passed, failed or was skipped.

## Inspector · Reviewer

![Inspector examining a change list with a magnifying glass](images/inspector.png)

Inspector reviews Builder's diff independently, in a fresh session: correctness,
scope, weakened guardrails, and whether the reports' claims are supported.

**Handoff** — `.crew/tasks/<task>/review.md`: claims checked, an evidence table,
an approval or a blocking verdict with specific findings, returned to Captain.

## Sentinel · Security

![Sentinel checking a keycard at an access-control terminal](images/sentinel.png)

Sentinel reviews dependencies, secrets, configuration, permissions and data
exposure in a fresh session, and explains how to address each blocker.

**Handoff** — `.crew/tasks/<task>/sentinel-report.md`: the risk table, evidence
rows for dependency licenses, secret scan and exposure review, and the four
handoff slots; `PASS`, `FAIL` or `BLOCKED` with the scanner stated as run,
skipped or unavailable.

## Scribe · Docs Keeper

![Scribe writing an annotation in an open notebook](images/scribe.png)

Scribe updates the docs a change affects and records significant decisions,
including why the team made them. Scribe may share Builder's session, but file
ownership is named explicitly in the Builder's report and the closeout
Contributors list.

**Handoff** — Updated documentation and an ADR when needed.

## Scout · User Acceptance Tester

![Scout following a setup guide at a clean workstation](images/scout.png)

Scout starts in a fresh session and clean environment with the release candidate
and the docs a user receives. It follows setup as written, completes the main
workflow, and records where the instructions stop being enough.

**Handoff** — `.crew/tasks/<task>/acceptance-report.md`, with a `Verdict:` of
PASS (Ready), FAIL (Blocked) or BLOCKED (Incomplete), plus the version and
environment tested, evidence table, steps, expected and actual results, and
suggested fixes. If browser tooling is unavailable Scout records a limitation and
`BLOCKED` (Incomplete) rather than silently passing.

## Dispatcher · Release

![Dispatcher using a radio console to hand off a release for approval](images/dispatcher.png)

Dispatcher confirms release readiness, prepares release notes and a rollback
plan, and hands the release to the human owner.

**Handoff** — A release package with readiness status, release notes and rollback
instructions.

## How they work together

Captain briefs Builder; Builder hands off the diff and checks. Gauntlet verifies
behavior against the brief while Inspector reviews the diff independently in a
fresh session. The review goes back to Captain, who writes `report.md` and records
accepted or changes requested in the assembly log in the same step, and sends a
failed review back to Builder. Sentinel and Scribe join when security or docs are
affected; Scout walks the journey of a first-time user for user-facing changes.
Inspector, Sentinel and Scout run in fresh sessions, and when the harness cannot
start one the current session writes a forwardable pending handoff under
`handoffs/` and marks the task incomplete until it is cleared. Dispatcher packages
the release, Scout's verdict included, for the human owner, who decides whether
to ship.
