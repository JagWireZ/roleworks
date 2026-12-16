# Task brief — <outcome in five words>

Template. Copy this file to `.crew/tasks/<task>/brief.md` at the host root and replace
every angle bracket. This file is read-only input: the task folder is scratch,
git-ignored and never committed. Delete any section that genuinely does not
apply and say why in **State**; do not leave a placeholder behind.

Scope: <one sentence: what this task changes>. Not in scope: <the adjacent thing
someone will assume is included>.

Owner role: Captain wrote this brief. It hands work to Builder, then Gauntlet,
then Inspector (never the author), then back to the Captain, who records the
outcome. Sentinel and Scribe join when the change touches their areas. Human
gates are named below.

## State when this brief was written

- Baseline: commit `<sha>`, `<clean | dirty>` tree.
- Roster: `roster.conf` enables `<roles>`, `skills.conf` enables `<skills>`;
  `./scripts/verify.sh --only crew` exits `<0, or the failure>`.
- `<command>` currently `<what it does>` — quote the output, not a summary.
- Relevant open decisions: `<decision record, or the blocking question>` — if one
  is unanswered, stop and name it. Do not invent policy to unblock yourself.

## Skills

Resolved by the Captain from `roster.conf` and `skills.conf` before this brief
was written: the skills toggled `on` in `skills.conf` whose `owner:` header
names the role or says `any`, plus the `stack_notes` entries, with the overlay
(`overlay_dir`, default `crew-local/`) winning over the crew folder's copy.
Load the skills named here:

| Role | Skills | Stack notes | Model |
| --- | --- | --- | --- |
| `<role>` | `<skill>`, `<skill>` | `<note, or none>` | `<model.<role>, or model.all, or unset>` |

Write the skill names only, plus the path when the overlay overrides a file
(`crew-local/agents/skills/<skill>.md`); a reader should not have to derive them
from the config. A role with no skills keeps its row and says `none`. Do not
write "the appropriate skills" — that is not a handoff. The **Model** column
copies `model.<role>` (or `model.all`) from `roster.conf`: a label for the
harness, not a setting the crew applies.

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

- Do: `<the change, in the imperative>`.
- Files: `<paths>`.
- Acceptance: `<exact command>` exits `<expected status>`. It must fail before the
  change; if it cannot fail, it is not the acceptance check.

### Slice 2 — <name>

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
- `bash <crew_dir>/scripts/check-handoff.sh <report>` exits 0 on the written
  reports: `Verdict:`, `exit=<n>`, `Not run:` and the artifact path are present.
- `review.md` exists and the Captain's closing row in `assembly.md` records
  `ACCEPTED`, `CHANGES REQUESTED` or `BLOCKED`.
- Guardrail levels in `docs/guardrails.md` match reality: nothing labeled
  `Enforced` without a command that fails when it breaks.
- `./scripts/verify.sh` exits 0, or its failure is reported as a failure.
- The final message states what was checked, what was not, and every assumption.
