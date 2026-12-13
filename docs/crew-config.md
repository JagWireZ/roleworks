# The crew config: `roster.conf`

A host that hires the crew keeps one small file at its root, `roster.conf`.
`scripts/hire.sh` writes it once from the default roster; the host edits its own
copy and the installer never overwrites it. It defines **the agent team only**:
roles, skills per role, stack notes and run limits. No project facts, no secrets,
no URLs, no paths outside the project — those belong in the host's own `docs/`.

`scripts/check-crew.sh` validates the file; `verify.sh` runs it as the `crew`
check. No config means exit `3`, which `verify.sh` counts as **skipped** — never
a pass. Decisions: [0007](./decisions/0007-crew-as-subfolder.md),
[0009](./decisions/0009-hiring-as-a-pinned-crew.md).

## Example

```ini
# roster.conf: the agent team only. No project facts.
crew_dir=roleworks
overlay_dir=crew-local

roles=captain builder gauntlet inspector sentinel scribe scout dispatcher

skills.all=handoff
skills.captain=choose-stack
skills.builder=add-feature fix-bug wire-verify
skills.gauntlet=add-test fix-bug
skills.inspector=review-diff
skills.sentinel=audit-dependencies
skills.scribe=record-decision
skills.dispatcher=prepare-release

stack_notes=node

# Optional: the top-level paths this project requires. Unset, an unlisted
# top-level folder is a notice; set, every folder must be listed here.
# layout=src tests docs

max_attempts=3
max_turns=40

# Optional model labels: one word per role, a label for the harness, not a
# setting the crew can apply. `model.all` covers every role with no line.
# model.all=sonnet
# model.builder=haiku
```

Every skill listed here names the role above it (or `any`) in its own header; a
skill under the wrong role fails the `crew` check, naming the line.

## Keys

| Key | Meaning | Validation |
| --- | --- | --- |
| `crew_dir` | The delivered crew folder, relative to the project root | Defaults to `roleworks`; the folder must exist |
| `overlay_dir` | The optional project overlay | Defaults to `crew-local`; need not exist |
| `roles` | Enabled roles, space-separated | Required; each needs `agents/roles/<role>.md` in the crew or the overlay |
| `skills.<role>` | Skills that role may use | Each must exist, and its header must name that role or `any` |
| `skills.all` | Skills every enabled role may use | Same existence check; no owner match required |
| `stack_notes` | Stack notes from `agents/skills/stacks/` | Each needs `agents/skills/stacks/<name>.md` |
| `layout` | Optional: required top-level paths | Relative words only; listed paths must exist, and every top-level folder must be listed. Unset, an unlisted folder is a notice |
| `model.all` | Optional: default model label | One word; never validated as a model name |
| `model.<role>` | Optional: label for one enabled role | One word; `<role>` must be in `roles` |
| `max_attempts` | Attempts per failing check | A number no greater than 3 |
| `max_turns` | Agent turns per task | A number no greater than 40 |

`roles` is required: a file with no roster describes no team, so it cannot be
validated.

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
  `model.<role>`, `max_attempts` and `max_turns` take one word; the rest take
  lists.
- An unknown key, duplicate key, or a line that is neither a comment nor
  `key=value` fails, naming the line — a typo cannot silently disable a check.
- A value may not contain `://`, start with `/`, or contain `..`: the file
  describes a team, not a location. Secrets are refused like anywhere else
  ([`guardrails.md`](./guardrails.md) §3).
- The same name in `overlay_dir` and `crew_dir` resolves to the overlay.
- The format is read by bash and by `node` with no new dependency
  ([0003](./decisions/0003-dependency-and-license-policy.md)).

## Skill headers

Every file in `agents/skills/*.md` opens with a block the validator reads, so it
never parses prose:

```markdown
<!-- crew-skill
owner: builder gauntlet
stacks: any
-->
```

- `owner:` — one or more role names, space-separated, or `any`. A role may only
  be configured with a skill that names it or says `any`.
- `stacks:` — stack notes that apply, or `any`.

A listed skill with no block, an empty or malformed line, or an owner that names
neither the configured role nor `any` fails the `crew` check. The human catalog
is `agents/skills/README.md`; the header is the part a script reads.

## Overlay

`crew-local/` (or whatever `overlay_dir` names) mirrors the crew's relative
paths: `agents/roles/<role>.md`, `agents/skills/<skill>.md`,
`agents/skills/stacks/<name>.md`. It is optional and never edited *into* the crew
folder, where the next pin move would replace the edit.

`.crew/` at the project root is not config and not overlay: it is git-ignored
task scratch, never read by this validator and never committed.

## Exit status

| Status | Meaning |
| --- | --- |
| `0` | The config is valid against this crew and overlay |
| `1` | At least one problem; every message names `roster.conf:<line>` and quotes the line |
| `3` | No config at all: reported `skipped` by `verify.sh`, never passed |

`PROJECT_ROOT` decides which config is validated, so a host wrapper validates the
host's roster while the crew's own checks still run against the crew repository.

`./scripts/check-crew.sh --print <key>` prints one effective value (`crew_dir`,
`overlay_dir`, `layout`, `roles`, …) and exits `0`, or exits `3` with no config.
`check-docs.sh` and the host wrapper read the config this way, so it is parsed in
exactly one place. An unknown key is exit `2`.
