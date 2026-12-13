# Acceptance report — <task>

Template. Copy this file to `.crew/tasks/<task>/acceptance-report.md` at the host
root and replace every angle bracket. The task folder is scratch: git-ignored, never
committed, lost on a clone. This is Scout's handoff: a report artifact, never a
verbal verdict (`docs/guardrails.md` §6). The four shapes below are what
`bash <crew_dir>/scripts/check-handoff.sh <report>` looks for; keep them literal.

Verdict: <PASS | FAIL | BLOCKED>

Map Scout's result onto the checked verdict:

| Scout result | `Verdict:` |
| --- | --- |
| Ready | `PASS` |
| Blocked | `FAIL` |
| Incomplete | `BLOCKED` |

## Version and environment

- Tested: `<version>`, `<environment>`.
- Not tested: <the environment or platform you did not try, or "nothing">.

## Steps attempted

| # | Step | Expected | Actual | Owner | Suggested fix |
| --- | --- | --- | --- | --- | --- |
| 1 | `<step from the docs>` | `<what the docs promised>` | `<what happened>` | docs / product / both | `<what to change>` |

Every attempted step keeps its row, including the ones that worked.

## Issues

<Each point where you had to guess, assume an undocumented prerequisite, or
apply a workaround, flagged docs, product, or both, with a suggested fix. "None"
when Ready.>

## Commands run

- `<exact command>` — exit=<n>
- `<exact command>` — exit=<n>

## Not run

Not run: <the journey or check you did not attempt and why, or "nothing">

## Artifact

Artifact: `.crew/tasks/<task>/acceptance-report.md`
