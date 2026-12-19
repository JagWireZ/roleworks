# Review — <task>

Template. Copy this file to `.crew/tasks/<task>/review.md` at the host root and replace
every angle bracket. The task folder is scratch: git-ignored, never committed,
lost on a clone. The four shapes below are what
`bash <crew_dir>/scripts/check-handoff.sh <report>` looks for; keep them literal.

Verdict: <PASS | FAIL | BLOCKED>

## Session

Session: <fresh | same-session | sub-agent | forwarded>

<!-- Inspector is a fresh-session role and never the author. Session mode is a
declaration, not proof of execution; if forwarded, name the handoff path
`.crew/tasks/<task>/handoffs/<NN>-<role>.md`. -->

## What was reviewed

- Diff: `<base>..<head>`, `<n>` files.
- Author: `<role>`. Inspector: `<role>`, never the author.

## Claims checked

Map each claimed check in the Builder/Gauntlet reports to the evidence you saw.
Supported/unsupported only — an unrun check is unverified, not passed. A claim
such as "interaction verified by preview smoke" when only HTTP asset serving ran
is a blocking finding: separate rendered/flipped interaction from assets served.

| Claim | Evidence checked | Supported? |
| --- | --- | --- |
| `<claim from build/test report>` | `<command/result or diff reading you verified>` | <supported / unsupported> |

## Evidence

| Check (what it establishes) | Status | Evidence | Coverage boundary |
| --- | --- | --- | --- |
| <e.g. Diff review> | <Passed | Failed | Skipped> | `<exact command or review action>` — exit=<n> | <what was not checked> |
| <e.g. Secret scan> | <Skipped> | <`gitleaks` unavailable> | <history and working tree unscanned> |

Statuses are exactly `Passed`, `Failed` or `Skipped`. `Skipped` requires a reason
and is never treated as passed.

## Findings

Ordered by severity; each names the file and line and what breaks.

1. <finding, or "none">
2. <finding>

## Commands run

- `<exact command>` — exit=<n>
- `<exact command>` — exit=<n>

## Not run

Not run: <the check you skipped and why, or "nothing">

## Workers

Workers: none

| Worker | Scope | Status | Evidence |
| --- | --- | --- | --- |

## Artifact

Artifact: `.crew/tasks/<task>/review.md`

## State

<What is approved, what is blocked, and the next check with the result it must
produce. For a task open beyond the brief, run targeted
`./scripts/verify.sh --only <check>` checks; full `verify.sh` is the closeout
gate.>
