# 0011. The review loop closes through the Captain

- Status: accepted
- Date: 2026-12-14

## Context

A host run turned a one-line page request into a build, a `build-report.md` the
contract did not define, and a closing message telling the human to start an
Inspector session. No review happened, no decision was recorded, and a license
failure the build report had found was left with no owner.

The contract allowed this. `agents/roles/builder.md` and
`agents/roles/gauntlet.md` both said the closing message *was* the handoff, while
`docs/guardrails.md` §6 says every handoff carries an artifact and a fresh
session reads files, not chat. The pipeline diagram ended at Inspector, with no
step that handed the review back or recorded what the Captain decided. The 0010
entry rule got the work started; it did not get it finished.

## Decision

The Builder's artifact is `.crew/tasks/<task>/build-report.md` and Gauntlet's is
`.crew/tasks/<task>/test-report.md`, both checked by `scripts/check-handoff.sh`.
After the build, the Captain names Inspector and gives it the brief and the
reports; Inspector writes `.crew/tasks/<task>/review.md`, and that report goes
back to the Captain. The Captain records `ACCEPTED`, `CHANGES REQUESTED` or
`BLOCKED` as the closing row of `.crew/tasks/<task>/assembly.md`. A task with no
review, or with changes requested and no next Builder pass, is not closed; a
blocker that needs the human is routed to a named decision file, not footnoted.

## Consequences

- A fresh session can start any step from files alone. The build report also
  carries what the author could not check, so the review does not inherit a
  silent assumption.
- One more artifact per task, and the Captain acts twice: once to brief, once to
  close.
- The sequence is **Documented**, not Enforced. `check-handoff.sh` checks the
  shape of each report; nothing observes that a review happened or that the
  closing row was written. Making the sequence enforced would need a task-state
  check; [`0012`](./0012-every-prompt-is-a-task.md) adds the first half of one.
- The host-owned `AGENTS.md` carries the new step and the installer never
  overwrites it, so an existing host needs a hand edit; under `0.x` that is a
  **Breaking** change, recorded in the `Unreleased` notes.
- The Captain's always-loaded set grows by the lines added to `AGENTS.md`,
  `CREW.md` and `docs/guardrails.md`; `docs/context-budget.md` carries the new
  counts.
