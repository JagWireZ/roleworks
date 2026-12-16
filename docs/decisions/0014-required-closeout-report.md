# 0014. A task is not complete without a Captain closeout report

- Status: accepted
- Date: 2026-12-16

## Context

Tasks closed on Inspector's `Verdict: PASS` alone, or on a clean committed
worktree with an assembly row saying `ACCEPTED`. That left no single entry point
for what shipped, what was verified, what remains open, the final commit, and
who contributed; and `verify.sh` could pass on a clean tree while the Captain's
closeout was missing. `.crew/` is git-ignored scratch, so a clone cannot prove
the report ever existed.

## Decision

The Captain writes `.crew/tasks/<task>/report.md` in the same step as the closing
row of `.crew/tasks/<task>/assembly.md`, after Inspector's verdict (and after
Sentinel/Scout when staffed). The report carries required literal fields:
`Outcome:`, `Final commit:`, `Delivered:`, a `Verified:` table
(`Check | Status | Evidence | Coverage boundary` with statuses exactly `Passed`,
`Failed` or `Skipped`), `Open evidence:` / `Not proven:`, `Baseline and scope:`,
`Contributors:`, and `Pending handoffs:`.

`scripts/check-closeout.sh [task]` validates closeout and runs in host mode as
the `closeout` check in `scripts/verify.sh`: it fails a task with activity beyond
the brief and no closing row, a closing row with a missing or incomplete report,
an outcome that disagrees with `review.md`, invalid Verified rows, pending
handoffs, or a missing/mismatched export. With no `.crew/tasks` scratch it exits
`3`, reported as skipped under `NOT PROVEN:`.

The durable host-owned export is `docs/reports/<task>.md`, written by
`scripts/export-report.sh <task>`. When `docs/reports/` exists, the export must
exist and match `report.md`.

## Consequences

- A clean committed worktree is no longer enough: an open task fails `closeout`
  locally, and mid-task roles run targeted `verify.sh --only <check>` checks and
  reserve full `verify.sh` for closeout.
- The report is the task's short entry point; detailed reports keep full commands
  and the main report links to them.
- Enforcement is honest: closeout is enforced locally when task scratch exists,
  not provable from a clone because `.crew/` is git-ignored. A CI checkout with
  no scratch reports `closeout` skipped, never passed.
- Host-owned `AGENTS.md` gets new closeout wording; existing hosts edit it by
  hand (see `CHANGELOG.md` upgrade notes).
