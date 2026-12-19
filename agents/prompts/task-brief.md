# Task brief — <outcome in five words>

Template. Copy this file to `.crew/tasks/<task>/brief.md` at the host root and replace
every angle bracket. This file is read-only input: the task folder is scratch,
git-ignored and never committed. Delete any section that genuinely does not
apply and say why in **State**; do not leave a placeholder behind.

Scope: <one sentence: what this task changes>. Not in scope: <the adjacent thing
someone will assume is included>.

Size: <small | standard>

`small` is allowed only within `small_diff_limit=` changed lines in
`roster.conf` (default 200); `verify.sh` fails a `small` task over the limit.
Use `standard` when unsure.

Owner role: Captain wrote this brief. It hands work to Builder, then Gauntlet,
then Inspector (never the author), then back to the Captain, who records the
outcome and writes `report.md`. Sentinel runs in a fresh session when the change
touches its areas; Scout runs in a fresh session when the change is user-facing;
Scribe joins when docs change. Human gates are named below.

## State when this brief was written

- Baseline: commit `<sha>`, `<clean | dirty>` tree.
- Roster: `roster.conf` enables `<roles>`, `skills.conf` enables `<skills>`;
  `./scripts/verify.sh --only crew` exits `<0, or the failure>`.
- `<command>` currently `<what it does>` — quote the output, not a summary.
- Relevant open decisions: `<decision record, or the blocking question>` — if one
  is unanswered, stop and name it. Do not invent policy to unblock yourself.

## Assigned roles

Only roles with a slice in this task appear here and in **Skills**. A role
enabled in `roster.conf` with no slice has no row and no assignment; send an
unstaffed enabled role only if its trigger applies below.

| Role | Slice | Trigger / session requirement |
| --- | --- | --- |
| `Captain` | Opens, routes and closes with `report.md` | May share with Builder; closes from report artifacts |
| `Builder` | `<slice>` | May share with Captain after this brief |
| `Gauntlet` | `<slice or remove row>` | May share with Builder/author |
| `Inspector` | Review the diff | Fresh session; never the author |
| `Sentinel` | `<required only on dependency, secret, config, permission or trust-boundary change>` | Fresh session when reviewing a change; never the author |
| `Scout` | `<required by default for user-facing, UI, workflow or setup changes when enabled; named journey below>` | Fresh session, clean environment; not the author |
| `Scribe` | `<the docs this change makes untrue, or remove row>` | May share with Builder; ownership explicit |
| `Dispatcher` | `<release slice when a release is needed, or remove row>` | Fresh enough for the release check; human gate |

Staffing rules:

- **Scout by default** for user-facing, UI, workflow or setup changes when Scout
  is enabled: name the journey and its browser/interaction acceptance check in
  the brief. If browser tooling is unavailable, Scout records `Skipped` /
  limitation and `Verdict: BLOCKED` (Incomplete) rather than silently passing;
  the Captain's main report carries the limitation.
- **Sentinel** is assigned for dependency, secret, config, permission or trust
  boundary changes when enabled. State the trigger in the brief.
- Do not list Dispatcher, Scribe, Scout or any other unstaffed role's skills when
  that role has no slice.

## Skills

Resolved by the Captain from `roster.conf` and `skills.conf` before this brief
was written: the skills toggled `on` in `skills.conf` whose `owner:` header
names an **assigned** role or says `any`, plus the `stack_notes` entries, with
the overlay (`overlay_dir`, default `crew-local/`) winning over the crew folder's
copy. List only assigned roles; a role with no slice has no row. Load the skills
named here:

| Role | Skills | Stack notes | Model |
| --- | --- | --- | --- |
| `<assigned role>` | `<skill>`, `<skill>` | `<note, or none>` | `<model.<role>, or model.all, or unset>` |

Write the skill names only, plus the path when the overlay overrides a file
(`crew-local/agents/skills/<skill>.md`); a reader should not have to derive them
from the config. An assigned role with no skills keeps its row and says `none`.
Do not write "the appropriate skills" — that is not a handoff. The **Model**
column copies `model.<role>` (or `model.all`) from `roster.conf`: a label for the
harness, not a setting the crew applies.

Validation: every assigned role is covered, and each named skill is enabled in
`skills.conf` and exists in the crew folder or the overlay. Unassigned enabled
roles are not listed.

## Declared paths

The files this task may touch. This set becomes `SCOPE_PATHS` for the scope check,
and anything outside it is scope creep even when it is an improvement.

```
<src/path/**>
<tests/path/**>
<docs/file.md>
```

## Slices

One at a time, each its own commit (`type: imperative summary`, one line, no
authorship).

### Slice 1 — <name>

- Owner: `<assigned role>`.
- Do: `<the change, in the imperative>`.
- Files: `<paths>`.
- Acceptance: `<exact command>` exits `<expected status>`. It must fail before the
  change; if it cannot fail, it is not the acceptance check.

### Slice 2 — <name>

- Owner: `<assigned role>`.
- Do: `<...>`.
- Files: `<paths>`.
- Acceptance: `<exact command>` exits `<expected status>`.

## Acceptance commands

Copy-pasteable, run on the **final** state, after the last edit. Prefer a copy of
the working tree over `HEAD`, so the check cannot hide behind uncommitted edits:

```bash
<command>; echo "exit=$?"
```

## Human gates

Do not pass any of these without an explicit yes (`docs/guardrails.md` §2):
deploy or publish outside the repository, push to a shared branch, package or
crew release, any spend, any migration against real data.

Task-specific gates: <e.g. adds a dependency, so `docs/decisions/0003` requires the
owner's approval first>.

## Limits

- 3 attempts per failing check, then stop and escalate with the output.
- 40 agent turns on this task, then stop and report what remains.
- Spend cap for this run: `<amount, set by the human>`. If unset, ask before
  anything that costs money.

## Done when

- Every slice's acceptance command was run on the final state, and the handoff
  quotes the command and its exit status — including the failure path.
- Every report carries the evidence table (`Check | Status | Evidence | Coverage
  boundary`) with statuses exactly `Passed`, `Failed` or `Skipped`, and
  `bash <crew_dir>/scripts/check-handoff.sh <report>` exits 0 on the written
  reports: `Verdict:`, `exit=<n>`, `Not run:` and the artifact path are present.
  On the minimal crew, Builder writes one compact `handoff.md` from
  `agents/prompts/handoff.md`; `review.md` stays separate.
- `review.md` exists, the Captain writes `.crew/tasks/<task>/report.md` in the
  same step as the closing row in `assembly.md`, and
  `bash <crew_dir>/scripts/check-closeout.sh <task>` exits 0. Any pending
  handoff under `handoffs/` is cleared first; `Pending handoffs: none` only after.
- Guardrail levels in `docs/guardrails.md` match reality: nothing labeled
  `Enforced` without a command that fails when it breaks.
- Full `./scripts/verify.sh` exits 0 at closeout, or its failure is reported as a
  failure. While the task is open beyond this brief, full `verify.sh` fails its
  `closeout` check by design; mid-task roles run targeted
  `./scripts/verify.sh --only <check>` checks and reserve full verify for closeout.
- The final message states what was checked, what was not, and every assumption.
