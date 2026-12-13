# Test report — <task>

Template. Copy this file to `.crew/tasks/<task>/test-report.md` at the host root and
replace every angle bracket. The task folder is scratch: git-ignored, never
committed, lost on a clone. The four shapes below are what
`bash <crew_dir>/scripts/check-handoff.sh <report>` looks for; keep them literal.

Verdict: <PASS | FAIL | BLOCKED>

## Commands run

One line per command, with the exit status in the checked shape:

- `<exact command>` — exit=<n>
- `<exact command>` — exit=<n>

## Results

<What passed, what failed, and the failure output verbatim. No summary of a
number you did not read from a command run in this task.>

## Not run

Not run: <the check you skipped and why, or "nothing">

## Artifact

Artifact: `.crew/tasks/<task>/test-report.md`

## State

<Commits landed, files half-done, and anything the next role inherits.>
