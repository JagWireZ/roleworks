# Compact handoff — <task>

Template for the minimal crew (`roles=captain builder inspector`). Copy this file
to `.crew/tasks/<task>/handoff.md` at the host root and replace every angle
bracket. It combines the Builder's build and test notes in one report; the
Inspector's `review.md` stays separate and the Captain still writes `report.md`
and the closing row in `assembly.md`.

There is no separate Gauntlet test report on the minimal crew: the test evidence
is the `verify.sh` output recorded here. That lowers assurance; state the
coverage boundary plainly.

Verdict: PASS   <!-- replace with PASS, FAIL or BLOCKED -->

Session: <same-session | fresh | forwarded>

## What changed

<One line per file, with its path and what it now does. Note Scribe-owned docs
explicitly. Name any file outside the brief's declared paths.>

## Evidence

| Check (what it establishes) | Status | Evidence | Coverage boundary |
| --- | --- | --- | --- |
| <e.g. verify.sh> | Passed | `<exact command>` — exit=0 | <what this does not prove> |
| <e.g. Unit tests> | Passed | `<exact command>` — exit=0 | <what this does not prove> |

Statuses are exactly `Passed`, `Failed` or `Skipped`; `Skipped` requires a reason.

## Commands run

- `<exact command>` — exit=0

Not run: <what was not checked and why>

## Baseline and scope

- Baseline commit: `<sha>`.
- Original scope command: `<command>` — exit=0.
- Allow-list change: <none | what changed and who approved it>.
- Rerun: `<command>` — exit=0 on the final state.

## Workers

Workers: none

| Worker | Scope | Status | Evidence |
| --- | --- | --- | --- |

Artifact: `.crew/tasks/<task>/handoff.md`
