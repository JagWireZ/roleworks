# Harness interop

How a host's agent harness loads the crew's contract and reports a run. Not in
scope: harness config files (the crew ships none), model choice, pipelines
([`ci-contract.md`](./ci-contract.md)).

## The one rule

The crew ships no harness file: no `CLAUDE.md`, no `.cursor/rules/`, no
`GEMINI.md`, no settings file. If a harness does not load `AGENTS.md` itself, the
**host** copies or links it into the file that harness reads. One contract, one
owner: a crew upgrade never rewrites a harness setting, and switching harness
keeps the same contract.

Every run needs the same three things: `AGENTS.md` at the host root (the
contract), `roster.conf` (the roster), `skills.conf` (the skill toggles), and the brief at `.crew/tasks/<task>/brief.md` at the
host root.

## Harness families

| Harness | File it loads | Passing the brief | Counting turns | Read-only Inspector |
| --- | --- | --- | --- | --- |
| Claude Code | `CLAUDE.md` at the root; newer versions may read `AGENTS.md` | Name the brief path in the first message | One message with the role's answer is one turn; `/clear` between roles | A fresh session in read-only permission mode |
| Cursor | A project rule (`.cursor/rules/` or the settings field) | Put the brief path and acceptance command in the chat or rule | One submitted message is one turn; a new chat per role | Ask mode, or a no-edit rule, in a separate chat |
| Codex CLI | `AGENTS.md` at the repository root | Name the brief path in the first prompt | One prompt with the final answer is one turn | Read-only sandbox |
| Gemini CLI | `GEMINI.md` (the context file name is a setting) | Point the context file at a copy or symlink of `AGENTS.md`, then name the brief | One prompt with the final answer is one turn | Sandbox in a separate session |
| Custom loop | Whatever the driver injects | Inject `AGENTS.md`, `roster.conf`, `skills.conf` and the brief path | The driver counts one model call ending in an answer | No write or shell tool |

Names and modes change between versions, so check what the harness loads. The
requirement does not change: the contract is reachable, the brief path is named,
the Inspector cannot write.

## If the harness only reads its own file

Copy or link once, in the host — never in the crew folder:

```bash
ln -s AGENTS.md CLAUDE.md          # one source of truth
cp AGENTS.md GEMINI.md             # or point the CLI's context setting at AGENTS.md
```

A symlink is the better default: `AGENTS.md` stays the file the host edits, and
`verify.sh` does not care which harness reads it. Commit the link or copy with the
host's own files.

## Passing the brief

Every handoff is a file, never a pasted conversation
([`guardrails.md`](./guardrails.md) §6):

1. The Captain writes `.crew/tasks/<task>/brief.md` at the host root.
2. The human starts the next role's session and names that path plus the
   acceptance command.
3. The role writes `test-report.md` or `review.md` in the same folder and runs
   `check-handoff.sh` on it before handing off.

`.crew/` is git-ignored scratch: it survives context loss on one machine, not a
clone. A decision that must survive goes to the host's `docs/decisions/`.

## Counting turns

The 40-turn cap ([`guardrails.md`](./guardrails.md) §8) is the human's count, not
the harness's: no harness reports "turns per task" in a form the crew can read.
Count one turn as one user message with the role's answer, reset when the role
changes, and record it in the task report. The crew never claims the cap is
enforced.

## What the crew does not do

- It does not write or update `CLAUDE.md`, `GEMINI.md`, `.cursor/rules/` or any
  settings file.
- It does not depend on a model, a permission mode or a slash command.
- It does not parse a transcript. A claim about a run comes from the report, and
  the report's slots are checked by `scripts/check-handoff.sh`.
