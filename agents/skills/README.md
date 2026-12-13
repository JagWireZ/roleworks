# skills/

Procedures agents load **on demand**, not by default. A skill is worth writing
when an agent has had to figure out the same thing twice.

## Rules

- One skill = one outcome = one file.
- Name it after the outcome: `add-migration.md`, not `db-notes.md`.
- State scope and non-goals in the first two lines.
- Give exact commands, not descriptions of commands.
- The last step must be a check that proves the skill worked.
- Link the `docs/` page it depends on instead of restating it.
- Record which role normally owns it.

Community skills installed with `npx skills add <owner/repo> --skill <name>` land
in `.agents/skills/`; pin them there rather than hand-editing.

## Machine-readable header

Every skill file opens with a block the validator reads, so
`scripts/check-crew.sh` never has to guess from prose:

```markdown
<!-- crew-skill
owner: builder gauntlet
stacks: any
-->
```

- `owner:` one or more role names from `agents/roles/`, space-separated, or
  `any`. A role may only be configured with a skill that names it or says `any`.
- `stacks:` stack notes that apply, from `agents/skills/stacks/`, or `any`.

A skill listed in `roster.conf` with no block, an empty `owner:` or
`stacks:` line, or an owner that does not match the configured role fails the
`crew` check. The format and the keys are in
[`../../docs/crew-config.md`](../../docs/crew-config.md).

## Catalog

| Skill | Owner role | Trigger | Node | Python |
| --- | --- | --- | --- | --- |
| `choose-stack` | Captain + Scribe | Before the first line of code | Active | Draft |
| `wire-verify` | Builder | New tooling added; `verify.sh` must learn it | Active | Draft |
| `add-feature` | Builder | Scoped feature request | Active | Draft |
| `fix-bug` | Builder + Gauntlet | Reproducible defect | Active | Draft |
| `add-test` | Gauntlet | Behavior exists without coverage | Active | Draft |
| `review-diff` | Inspector | Before any merge | Active | Draft |
| `audit-dependencies` | Sentinel | New dependency proposed | Active | Draft |
| `record-decision` | Scribe | Expensive-to-reverse choice | Active | Draft |
| `prepare-release` | Dispatcher | Verified change ready to ship | Active | Draft |
| `handoff` | Any | Task moves between roles | Active | Draft |

Statuses are **per stack**, `Planned` → `Draft` → `Active`: a skill is `Active`
only where it has been run successfully at least once. Node is proven by the
first project's dry run ([`decisions/0005`](../../docs/decisions/0005-first-project-stack.md));
Python is untested, so every skill is `Draft` there even though its file is the
same. Commands: [`stacks/python.md`](./stacks/python.md).

## Sequence for a host's first change

Hire the crew first (`roleworks/scripts/hire.sh`, see `docs/hiring.md`), then
walk the thin loop in this order:

1. `choose-stack`
2. `wire-verify`
3. `add-feature`
4. `review-diff`

`fix-bug`, `add-test`, `audit-dependencies`, `record-decision`,
`prepare-release` and `handoff` cover the rest of the loop;
`docs/template-history/build-skills-library.md` is the crew-internal work order
that authored and ran them.

Do not hand-edit a skill in the crew folder: a local edit is lost on the next pin
move. To change which skills a role uses, edit `skills.<role>` in `roster.conf`;
to replace a skill's contents, put a file of the same name in
`crew-local/agents/skills/` and name it in the config. The overlay wins.

## Stack notes

Skills call `./scripts/verify.sh --only <check>`; the command that check runs is
stack-specific and lives in `agents/skills/stacks/<stack>.md`. `--only test` is
the portable alias: it selects whichever test runner `verify.sh` discovered.

| Note | Stack | Status |
| --- | --- | --- |
| [`stacks/node.md`](./stacks/node.md) | TypeScript on Node with Vitest | Active |
| [`stacks/python.md`](./stacks/python.md) | Python: ruff, mypy, pytest, pip-licenses | Draft |

A note is `Draft` until a project on that stack has run its commands end to end.
`stacks/` is documentation, not a skill, so the catalog check does not require an
entry here for it.

## Template

```markdown
<!-- crew-skill
owner: <role from agents/roles/, or any>
stacks: <stack notes that apply, or any>
-->

# <Outcome>

Scope: <what this covers>. Not in scope: <what it must not touch>.
Owner role: <role from agents/roles/>.

## Inputs

- <files, env vars, prior state>

## Steps

1. Run `<command>`; expect <output>.
2. Edit `<file>` so that <observable result>.

## Done when

- `<command>` exits 0 and <check> shows <expected output>.
- `./scripts/verify.sh` passes.
```
