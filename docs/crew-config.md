# The crew config: `roster.conf` and `skills.conf`

A host that hires the crew keeps two small files at its root: `roster.conf` for
the agent team (roles, stack notes, layout, limits) and `skills.conf` for the
skills that team may use. `scripts/hire.sh` writes both once from the defaults;
the host edits its own copies and the installer never overwrites them. They
define **the agent team only**: no project facts, no secrets, no URLs, no paths
outside the project — those belong in the host's own `docs/`.

`scripts/check-crew.sh` validates both files; `verify.sh` runs it as the `crew`
check. No `roster.conf` means exit `3`, which `verify.sh` counts as **skipped** —
never a pass. Decisions: [0007](./decisions/0007-crew-as-subfolder.md),
[0009](./decisions/0009-hiring-as-a-pinned-crew.md),
[0013](./decisions/0013-skill-enable-toggles.md).

## Example

```ini
# roster.conf: the agent team only. No project facts.
crew_dir=roleworks
overlay_dir=crew-local

roles=captain builder gauntlet inspector sentinel scribe scout dispatcher

# Skills are toggled in skills.conf, not here.

stack_notes=node

# Optional: the top-level paths this project requires. Unset, an unlisted
# top-level folder is a notice; set, every folder must be listed here.
# layout=src tests docs

max_attempts=3
max_turns=40

# Task size: a brief marked Size: small must stay within this many changed lines.
small_diff_limit=200

# Optional risk-scaled review (default off); high_risk_paths= has no guessed default.
# review_by_risk=off
# high_risk_paths=src/auth/ payments/

# Optional delegation (off by default); only these five roles may delegate.
# delegate.builder=off
# delegate.scout=off
# delegate.gauntlet=off
# delegate.inspector=off
# delegate.sentinel=off
# max_workers=3

# Commit history brief check (Workstream 3). product_paths= has no guessed
# default; SCOPE_PATHS overrides it per run.
product_paths=src tests
require_task_trailer=warn

# Optional model labels: one word per role, a label for the harness, not a
# setting the crew can apply. `model.all` covers every role with no line.
# model.all=sonnet
# model.builder=haiku
```

```ini
# skills.conf: enable (on) or disable (off) available skills. No project facts.
# One skill per line: <name>=on|off; a missing line is off.
handoff=on
choose-stack=on
add-feature=on
review-diff=on
hipaa=off
```

## `skills.conf`

`skills.conf` is the single toggle list for available skills. One line per
skill: `<name>=on` or `<name>=off`; a skill with no line is off. To enable or
disable a skill, change its value and re-run `./scripts/verify.sh` — no role
wiring to edit, no crew folder to touch.

- A skill name is the filename without `.md` in a tier (`core/`, `roles/`,
  `domains/`) or the legacy flat path, resolved in the overlay first.
- Values are exactly `on` or `off`. An unknown skill name, duplicate line,
  malformed name or other value fails the `crew` check, naming `skills.conf:<line>`.
- Every listed skill's `owner:` header is validated for shape; an enabled skill
  is available to the roles its header names (or all roles for `any`). A skill
  whose owner role is not in `roles=` stays enabled but no role can use it.
- Every available skill is listed in
  [`agents/templates/skills.host.conf`](../agents/templates/skills.host.conf),
  which `scripts/hire.sh` copies; the defaults are all core, role craft and
  generic domain skills `on`, and the compliance regimes `hipaa`, `fedramp`,
  `soc2`, `pci-dss`, `gdpr`, `iso-27001` and `cis-controls` `off` until a
  project opts in.
- `scripts/check-crew.sh --print skills` prints the enabled skill names in file
  order.

## `roster.conf` keys

| Key | Meaning | Validation |
| --- | --- | --- |
| `crew_dir` | The delivered crew folder, relative to the project root | Defaults to `roleworks`; the folder must exist |
| `overlay_dir` | The optional project overlay | Defaults to `crew-local`; need not exist |
| `roles` | Enabled roles, space-separated | Required; each needs `agents/roles/<role>.md` in the crew or the overlay |
| `stack_notes` | Stack notes from `agents/skills/stacks/` | Each needs `agents/skills/stacks/<name>.md` |
| `layout` | Optional: required top-level paths | Relative words only; listed paths must exist, and every top-level folder must be listed. Unset, an unlisted folder is a notice |
| `model.all` | Optional: default model label | One word; never validated as a model name |
| `model.<role>` | Optional: label for one enabled role | One word; `<role>` must be in `roles` |
| `max_attempts` | Attempts per failing check | A number no greater than 3 |
| `max_turns` | Agent turns per task | A number no greater than 40 |
| `product_paths` | Paths/globs the history trailer check treats as product code | Optional list; no default is guessed (unset skips with `NOT PROVEN:`); `SCOPE_PATHS` overrides per run |
| `small_diff_limit` | Changed-line ceiling for a brief marked `Size: small` | Positive number; defaults to 200 when unset |
| `review_by_risk` | Risk-scaled review policy | `off` (default) or `on`; Inspector floor applies either way |
| `high_risk_paths` | Paths that add a second fresh reviewer when `review_by_risk=on` | Optional list; no guessed default |
| `delegate.<role>` | Allows one of builder, scout, gauntlet, inspector or sentinel to use workers | `on` or `off` (default off); captain/dispatcher fail |
| `max_workers` | Concurrent workers per role and crew-wide | Positive number no greater than 3 (default 3) |
| `require_task_trailer` | Commit-history trailer rule | `warn` (default), `on` or `off`; missing `Crew-Task:` trailers warn in `warn`, fail in `on`, skip in `off` |

`roles` is required: a file with no roster describes no team, so it cannot be
validated. `skills.all` and `skills.<role>` are retired: a host that still has
them gets a failure pointing at `skills.conf`.

`crew_version` is a legacy key: the validator accepts and ignores it, so an old
roster keeps parsing. New rosters are written without it.

`model.all` and `model.<role>` are **labels, not settings**: the value is free
text the Captain copies into the brief's Model column. The validator checks only
that it is one word and that `<role>` is enabled.

The role floor is checked here, not by prose: `builder` without `inspector` fails
the `crew` check. Whether the Inspector is the author is not observable, so that
half stays Documented ([`guardrails.md`](./guardrails.md) §7).

## Format and parser rules

- One `key=value` per line. `#` starts a comment on its own line; blank lines are
  ignored.
- Values are space-separated words. `crew_dir`, `overlay_dir`, `model.all`,
  `model.<role>`, `max_attempts`, `max_turns`, `require_task_trailer`, `small_diff_limit`, `review_by_risk`, `max_workers` and `delegate.<role>` take one
  word; the rest take lists. `skills.conf` takes one `<name>=on|off` per line.
- An unknown key, duplicate key, or a line that is neither a comment nor
  `key=value` fails, naming the line — a typo cannot silently disable a check.
- A value may not contain `://`, start with `/`, or contain `..`: the files
  describe a team, not a location. Secrets are refused like anywhere else
  ([`guardrails.md`](./guardrails.md) §3).
- The same name in `overlay_dir` and `crew_dir` resolves to the overlay.
- The format is read by bash and by `node` with no new dependency
  ([0003](./decisions/0003-dependency-and-license-policy.md)).

## Skill headers

Every skill file in `agents/skills/<tier>/*.md` (tiers `core/`, `roles/`,
`domains/`, or legacy flat `agents/skills/*.md`) opens with a block the validator
reads, so it never parses prose:

```markdown
<!-- crew-skill
owner: builder gauntlet
stacks: any
-->
```

- `owner:` — one or more role names, space-separated, or `any`. The Captain
  assigns an enabled skill only to a role its header names (or any role for
  `any`).
- `stacks:` — stack notes that apply, or `any`.

A skill in `skills.conf` with no block, an empty or malformed `owner:`/`stacks:`
line, or a missing file fails the `crew` check. The human
catalog is `agents/skills/README.md`; the header is the part a script reads.

## Overlay

`crew-local/` (or whatever `overlay_dir` names) mirrors the crew's relative
paths: `agents/roles/<role>.md`, `agents/skills/<tier>/<skill>.md` (or legacy
flat `agents/skills/<skill>.md`), `agents/skills/stacks/<name>.md`. It is
optional and never edited *into* the crew folder, where the next pin move would
replace the edit.

`.crew/` at the project root is not config and not overlay: it is git-ignored
task scratch, never read by this validator and never committed.

## Exit status

| Status | Meaning |
| --- | --- |
| `0` | The config is valid against this crew and overlay |
| `1` | At least one problem; every message names `roster.conf:<line>` or `skills.conf:<line>` and quotes the line |
| `3` | No `roster.conf` at all (or no `skills.conf` for `--print skills`): reported `skipped` by `verify.sh`, never passed |
| `2` | `PROJECT_ROOT` is not a directory, or `--print` got an unknown key |

`PROJECT_ROOT` decides which config is validated, so a host wrapper validates the
host's roster while the crew's own checks still run against the crew repository.

`./scripts/check-crew.sh --print <key>` prints one effective value (`crew_dir`,
`overlay_dir`, `layout`, `roles`, `skills`, `stack_notes`, `max_attempts`,
`max_turns`, `product_paths`, `require_task_trailer`, …) and exits `0`, or exits
`3` with no config. `check-docs.sh` and the
host wrapper read the config this way, so it is parsed in exactly one place. An
unknown key is exit `2`.
