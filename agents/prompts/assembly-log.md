# Assembly log — <task>

Template. Copy this file to `.crew/tasks/<task>/assembly.md` at the host root,
next to `brief.md` and the reports, and replace every angle bracket. Scratch:
git-ignored, never committed, lost on a clone. The Captain creates the log with the
brief, each role appends its row when it hands off, and the Captain closes it
after review. The Captain writes the closing row and
`.crew/tasks/<task>/report.md` in the same step.

One row per role that acted, in the order it acted. The row records the same
handoff the banner announced in the chat
([`agents/roles/README.md`](../roles/README.md) § Saying who acted): the banner
is for whoever is watching, this table for whoever reads the task afterwards.

| Role | Artifact | Command | Exit | Verdict |
| --- | --- | --- | --- | --- |
| Captain | `.crew/tasks/<task>/brief.md` | — | `n/a` | `n/a` |
| Builder | `.crew/tasks/<task>/build-report.md` | `bash <crew_dir>/scripts/check-handoff.sh <build-report>` | 0 | PASS |
| Gauntlet | `.crew/tasks/<task>/test-report.md` | `bash <crew_dir>/scripts/check-handoff.sh <test-report>` | 0 | PASS |
| Inspector | `.crew/tasks/<task>/review.md` | `bash <crew_dir>/scripts/check-handoff.sh <review>` | 0 | PASS |
| Captain | `.crew/tasks/<task>/report.md` | `bash <crew_dir>/scripts/check-closeout.sh <task>` | 0 | ACCEPTED |

Rules:

- **Exit** is the status of the command in that row, copied from the run. A role
  whose command did not run writes `not run` and its verdict is `BLOCKED`, never
  `PASS`. A role that hands work on before any check, such as Captain handing the
  brief to Builder, writes `n/a` and `—` in Command.
- **Verdict** is that role's own call. It is `n/a` where no check was that role's
  to run; the Captain's closing row records the task outcome (`ACCEPTED`,
  `CHANGES REQUESTED` or `BLOCKED`) instead.
- **The brief is not a report.** The four slots `check-handoff.sh` reads belong
  to `build-report.md`, `test-report.md`, `review.md`, `acceptance-report.md` and
  `sentinel-report.md`; a correct `brief.md` fails that check by design. Do not
  run it on the brief, and never copy a `PASS` for one.
- **A role that did not act has no row.** The log shows the assembly that
  happened, not the roster that was available. A role that acts twice, such as
  the Captain opening and closing the task, gets a row per action, in order.
- **The closing row is the task's decision and points at `report.md`.** After
  review the Captain records `ACCEPTED` (`Verdict: PASS`), `CHANGES REQUESTED`
  (`FAIL`, followed by the next Builder row or next-pass handoff) or `BLOCKED`
  (a human decision the closing row names). It records the closeout command and
  its exit status, and is written in the same step as `report.md`. A folder with
  a brief and no closing Captain row is an open task, not a finished one.
- The table is a record, not evidence, and not a report: `check-handoff.sh` does
  not read it, and it never replaces the report's `exit=` line. The closeout
  check reads the closing row, `report.md` and handoffs. Do not mark it enforced
  anywhere stronger than `docs/guardrails.md` states.
