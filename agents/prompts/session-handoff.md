# Session handoff — <task> — <role>

Template. Copy this file to `.crew/tasks/<task>/handoffs/<NN>-<role>.md` at the
host root, using a two-digit order (`01-inspector.md`, `02-sentinel.md`,
`03-scout.md`), when the harness cannot start a fresh sub-agent/session for a role
that needs one. One file per pending independent role. Create it in the same step
as the producer's report, and update `assembly.md` / the current report first.

Status: pending

Next role: <inspector | sentinel | scout | captain>

Task: `.crew/tasks/<task>/`

Inputs: `.crew/tasks/<task>/brief.md`, `.crew/tasks/<task>/build-report.md`, <other reports to read>

Artifact to write: `.crew/tasks/<task>/<report>.md`

Command: `bash <crew_dir>/scripts/check-handoff.sh .crew/tasks/<task>/<report>.md` (expected exit 0)

## Prompt

<A self-contained pasteable prompt for the user to forward verbatim. It names the
role file `<crew_dir>/agents/roles/<role>.md`, every input path, the scope and
covered boundary, the required evidence table
(Check | Status | Evidence | Coverage boundary), the artifact path, the banner
line `[crew] <Role> — <what it does> → <artifact>`, how to mark this handoff
cleared, and the rule not to modify other roles' work.>

## Clearing

The next session reads this file first, performs the role, writes the artifact,
runs the Command above, then edits this file:

- `Status: cleared` (replace `pending`)
- `Cleared: <artifact path> — exit=<n> (check-handoff: PASS)` (append the line)

A cleared handoff stays for audit until closeout. `scripts/check-closeout.sh`
rejects any `Status: pending` file and requires the cleared line. The task is not
complete until every pending handoff is cleared, `report.md` exists, and the
Captain closing row is recorded.
