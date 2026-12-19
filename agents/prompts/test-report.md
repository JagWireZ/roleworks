# Test report — <task>

Template. Copy this file to `.crew/tasks/<task>/test-report.md` at the host root and
replace every angle bracket. The task folder is scratch: git-ignored, never
committed, lost on a clone. The four shapes below are what
`bash <crew_dir>/scripts/check-handoff.sh <report>` looks for; keep them literal.

Verdict: <PASS | FAIL | BLOCKED>

Coverage boundary: <what this report does not prove; e.g. assertion sensitivity
was not demonstrated unless a boundary/mutation test ran>

## Session

Session: <fresh | same-session | sub-agent | forwarded>

<!-- A declaration, not proof of execution. If forwarded, name the handoff path:
`.crew/tasks/<task>/handoffs/<NN>-<role>.md`. -->

## Evidence

| Check (what it establishes) | Status | Evidence | Coverage boundary |
| --- | --- | --- | --- |
| <Claim label, e.g. Acceptance tests> | <Passed | Failed | Skipped> | `<exact command>` — exit=<n> | <what this does not prove> |
| <e.g. Boundary/mutation check> | <Passed | Failed | Skipped> | `<exact command>` — exit=<n> | <Assertion sensitivity demonstrated only for X> |

Statuses are exactly `Passed`, `Failed` or `Skipped`. `Skipped` requires a reason
and is never treated as passed. A missing-module failure is not evidence that
assertions catch bad data; either name the boundary/mutation test that ran or say
plainly that assertion sensitivity was not demonstrated.

## Commands run

One line per command, with the exit status in the checked shape:

- `<exact command>` — exit=<n>
- `<exact command>` — exit=<n>

## Results

<What passed, what failed, and the failure output verbatim. No summary of a
number you did not read from a command run in this task.>

## Not run

Not run: <the check you skipped and why, or "nothing">

## Workers

Workers: none

| Worker | Scope | Status | Evidence |
| --- | --- | --- | --- |

## Artifact

Artifact: `.crew/tasks/<task>/test-report.md`

## State

<Commits landed, files half-done, and anything the next role inherits. For a task
open beyond the brief, run targeted `./scripts/verify.sh --only <check>` checks;
full `verify.sh` is the closeout gate.>
