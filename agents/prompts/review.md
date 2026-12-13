# Review — <task>

Template. Copy this file to `.crew/tasks/<task>/review.md` at the host root and replace
every angle bracket. The task folder is scratch: git-ignored, never committed,
lost on a clone. The four shapes below are what
`bash <crew_dir>/scripts/check-handoff.sh <report>` looks for; keep them literal.

Verdict: <PASS | FAIL | BLOCKED>

## What was reviewed

- Diff: `<base>..<head>`, `<n>` files.
- Author: `<role>`. Inspector: `<role>`, never the author.

## Findings

Ordered by severity; each names the file and line and what breaks.

1. <finding, or "none">
2. <finding>

## Commands run

- `<exact command>` — exit=<n>
- `<exact command>` — exit=<n>

## Not run

Not run: <the check you skipped and why, or "nothing">

## Artifact

Artifact: `.crew/tasks/<task>/review.md`

## State

<What is approved, what is blocked, and the next check with the result it must
produce.>
