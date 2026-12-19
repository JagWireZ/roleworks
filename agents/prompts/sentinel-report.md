# Sentinel report — <task>

Template. Copy this file to `.crew/tasks/<task>/sentinel-report.md` at the host
root and replace every angle bracket. The task folder is scratch: git-ignored,
never committed, lost on a clone. Sentinel runs in a fresh session when reviewing
a change and is never the author. Keep the four literal shapes
`bash <crew_dir>/scripts/check-handoff.sh <report>` reads.

Verdict: PASS

<!-- Change PASS to FAIL when a finding is a blocker, or BLOCKED when Sentinel
cannot inspect the change. Map verdicts: PASS = no blocker; FAIL = at least one
blocker; BLOCKED = cannot inspect. -->

## Session

Session: <fresh | same-session | sub-agent | forwarded>

<!-- A declaration, not proof of execution. If forwarded, name the handoff path:
`.crew/tasks/<task>/handoffs/<NN>-<role>.md`. -->

## Risk table

| Item | Severity | Mitigation | Blocker |
| --- | --- | --- | --- |
| `<file:line>` | <low / med / high> | `<what to do>` | <yes / no> |

## Evidence

| Check (what it establishes) | Status | Evidence | Coverage boundary |
| --- | --- | --- | --- |
| Dependency licenses | <Passed | Failed | Skipped> | `<exact command>` — exit=<n> | <installed tree only; not transitive services> |
| Secret scan | <Skipped> | <`gitleaks` unavailable or `gitleaks dir --redact .` — exit=<n>> | <history and working tree unscanned when skipped> |
| Exposure review | <Passed | Failed | Skipped> | `<files reviewed or command>` — exit=<n> | <what was not inspected> |

Statuses are exactly `Passed`, `Failed` or `Skipped`. `Skipped` requires a reason
and is never a pass. A scanner that is unavailable is `Not run:`, never passed.

## Commands run

- `<exact command>` — exit=<n>

## Not run

Not run: <<the scanner or check you could not run and why — name gitleaks when
absent — or "nothing">>

## Workers

Workers: none

| Worker | Scope | Status | Evidence |
| --- | --- | --- | --- |

## Artifact

Artifact: `.crew/tasks/<task>/sentinel-report.md`

## State

<Open blockers, the human decision they need (for example a copyleft license
exception under docs/decisions/0003), and what remains unverified.>
