# Build report — <task>

Template. Copy this file to `.crew/tasks/<task>/build-report.md` at the host root
and replace every angle bracket. The task folder is scratch: git-ignored, never
committed, lost on a clone. The four shapes below are what
`bash <crew_dir>/scripts/check-handoff.sh <report>` looks for; keep them literal.

Verdict: <PASS | FAIL | BLOCKED>

`PASS` means the acceptance command exits 0 on the final state. `FAIL` means it
ran and did not. `BLOCKED` means it could not run, or a gate the brief names was
not passed — say which in **Not run**.

## What changed

<One line per file, with the path and what it now does. A file outside the
brief's declared paths is scope creep: name it under **State**, do not hide it.>

## Commands run

One line per command, with the exit status in the checked shape:

- `<exact command>` — exit=<n>
- `<exact command>` — exit=<n>

## Not run

Not run: <the check you skipped and why, or "nothing">

## Artifact

Artifact: `.crew/tasks/<task>/build-report.md`

## State

<Commits landed, files half-done, and what the next role inherits — including a
failure or a skipped check the author could not close.>
