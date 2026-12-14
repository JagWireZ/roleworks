# Assembly log — <task>

Template. Copy this file to `.crew/tasks/<task>/assembly.md` at the host root,
next to `brief.md` and the reports, and replace every angle bracket. Scratch:
git-ignored, never committed, lost on a clone. This file is read-only input; do
not edit it in place.

One row per role that acted, in the order it acted. The row records the same
handoff the banner announced in the chat
([`agents/roles/README.md`](../roles/README.md) § Saying who acted): the banner
is for whoever is watching, this table for whoever reads the task afterwards.

| Role | Artifact | Command | Exit | Verdict |
| --- | --- | --- | --- | --- |
| Captain | `.crew/tasks/<task>/brief.md` | — | `n/a` | `n/a` |
| Builder | `src/auth/**` (3 files) | `./scripts/verify.sh --only test` | 0 | PASS |
| Gauntlet | `.crew/tasks/<task>/test-report.md` | `<command>` | `<n>` | `<PASS, FAIL or BLOCKED>` |
| Inspector | `.crew/tasks/<task>/review.md` | `bash <crew_dir>/scripts/check-handoff.sh <review>` | 0 | PASS |

Rules:

- **Exit** is the status of the command in that row, copied from the run. A role
  whose command did not run writes `not run` and its verdict is `BLOCKED`, never
  `PASS`. A role that hands work on before any check, such as Captain handing the
  brief to Builder, writes `n/a` and `—` in Command.
- **Verdict** is that role's own call. It is `n/a` where no check was that role's
  to run.
- **The brief is not a report.** The four slots `check-handoff.sh` reads belong
  to `test-report.md`, `review.md` and `acceptance-report.md`; a correct
  `brief.md` fails that check by design. Do not run it on the brief, and never
  copy a `PASS` for one.
- **A role that did not act has no row.** The log shows the assembly that
  happened, not the roster that was available.
- The table is a record, not evidence, and not a report: `check-handoff.sh` does
  not read it, and it never replaces the report's `exit=` line. Do not mark it
  enforced anywhere.
