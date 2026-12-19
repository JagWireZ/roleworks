# Build report — <task>

Template. Copy this file to `.crew/tasks/<task>/build-report.md` at the host root
and replace every angle bracket. The task folder is scratch: git-ignored, never
committed, lost on a clone. The four shapes below are what
`bash <crew_dir>/scripts/check-handoff.sh <report>` looks for; keep them literal.

Verdict: <PASS | FAIL | BLOCKED>

`PASS` means the acceptance command exits 0 on the final state. `FAIL` means it
ran and did not. `BLOCKED` means it could not run, or a gate the brief names was
not passed — say which in **Not run**.

## Session

Session: <fresh | same-session | sub-agent | forwarded>

<!-- A declaration, not proof of execution. If forwarded, name the handoff path:
`.crew/tasks/<task>/handoffs/<NN>-<role>.md`. -->

## What changed

<One line per file, with the path and what it now does. Mark files owned by
another role explicitly, e.g. `docs/architecture.md — Scribe-owned: ...` so shared
docs are not implied to be Builder work. A file outside the brief's declared paths
is scope creep: name it under **State**, do not hide it.>

## Evidence

| Check (what it establishes) | Status | Evidence | Coverage boundary |
| --- | --- | --- | --- |
| <Claim label, e.g. Unit tests> | <Passed | Failed | Skipped> | `<exact command>` — exit=<n> | <what this does not prove> |
| <e.g. Production build> | <Passed | Failed | Skipped> | `<exact command>` — exit=<n> | <Build output only> |

Statuses are exactly `Passed`, `Failed` or `Skipped`. `Skipped` requires a reason
and is never treated as passed. Keep the coverage boundary beside the claim: a
missing-module failure does not prove assertions would catch bad data, and an HTTP
asset serve does not prove rendered or interactive behavior.

## Commands run

One line per command, with the exit status in the checked shape:

- `<exact command>` — exit=<n>
- `<exact command>` — exit=<n>

## Baseline and scope

- Baseline commit: `<sha>`.
- `SCOPE_PATHS`: `<the declared path set used>`.
- Original scope run: `<exact command>` — exit=<n> (quote the original failure
  when it failed; never omit it).
- Rerun: `<exact command>` — exit=<n> after any allow-list change.
- Allow-list change: <none | path added by <owner> because <reason>>.

## Not run

Not run: <the check you skipped and why, or "nothing">

## Workers

Workers: none

| Worker | Scope | Status | Evidence |
| --- | --- | --- | --- |

## Artifact

Artifact: `.crew/tasks/<task>/build-report.md`

## State

<Commits landed, files half-done, and what the next role inherits — including any
failure or skipped check the author could not close. For a task open beyond the
brief, run targeted `./scripts/verify.sh --only <check>` checks; full `verify.sh`
is the closeout gate and its `closeout` check fails until Captain closeout.>
