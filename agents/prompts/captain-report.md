# Closeout report — <task>

Template. Copy this file to `.crew/tasks/<task>/report.md` at the host root and
replace every angle bracket. Write it in the same step as the Captain closing row
in `.crew/tasks/<task>/assembly.md`, after Inspector's verdict (and after
Sentinel/Scout when staffed). This is the task's entry point: one short read
covering what shipped, what was verified, what remains open, the final commit,
and one line per contributor. The host-owned durable export is
`docs/reports/<task>.md`, written by `bash <crew_dir>/scripts/export-report.sh <task>`.

Status line: <task> — <Inspector approved, Captain closeout pending | ACCEPTED | CHANGES REQUESTED | BLOCKED>

Outcome: <ACCEPTED | CHANGES REQUESTED | BLOCKED>

Final commit: `<sha>`

Session: <fresh | same-session | sub-agent | forwarded>

Human decision: <only when Outcome is BLOCKED: the exact question the human owes; otherwise delete this line>

## Delivered

<What shipped, in a few lines, and the exact commands to run locally. Link detailed
reports under .crew/tasks/<task>/ instead of pasting them.>

```bash
<exact command to run the delivered behavior locally>
```

## Verified

One row per check that establishes something. Keep `Passed`, `Failed` and
`Skipped` literal, put the command and exit status in Evidence, and put the
coverage boundary beside every claim — a check proves only what its row says.

| Check | Status | Evidence | Coverage boundary |
| --- | --- | --- | --- |
| <Claim label, e.g. Deck data> | <Passed | Failed | Skipped> | `<exact command>` — exit=<n> | <what this does not prove> |
| <e.g. HTTP serving> | <Passed | Failed | Skipped> | `<exact command>` — exit=<n> | <Assets served; not rendered or interactive> |
| <e.g. Browser interaction> | <Skipped> | <reason, e.g. scanner/browser absent> | <what stays unverified> |

## Open evidence

<Every skipped check, limitation and unresolved risk, including browser
availability and a skipped secret scan. Never claim a check you did not run;
"Not proven:" is an accepted heading too.>

## Baseline and scope

- Baseline commit: `<sha>`.
- Original scope command: `<exact command>` — exit=<n>.
- Allow-list change: <none | path added by <owner> because <reason>>.
- Rerun: `<exact command>` — exit=<n> on commit `<sha>`.

Record the original failure and the rerun once, with the baseline checkout and
any owner-approved allow-list change. Never summarize a failed first run as
"all commands passed".

## Contributors

One line per role that actually acted, in order; link the detailed artifact and
do not paste skill inventories or routine command output. Name file ownership
explicitly when roles share files (for example Builder owns app code/tests;
Scribe owns `docs/architecture.md` and README).

- Captain — scoped and routed the work → `.crew/tasks/<task>/brief.md`
- Builder — <what changed> → `.crew/tasks/<task>/build-report.md`
- Scribe — <docs owned> → `.crew/tasks/<task>/build-report.md` (ownership noted)
- Inspector — reviewed the diff → `.crew/tasks/<task>/review.md`
- Captain — wrote this closeout report → `.crew/tasks/<task>/report.md`

Pending handoffs: none

<If any handoff is pending, list its path here instead of none; the task is
incomplete until all are cleared with Status: cleared and the Captain closeout is
recorded.>
