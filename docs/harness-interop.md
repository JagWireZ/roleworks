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

## Session independence

Fresh sessions are a protocol requirement, not something a command can prove.
The report's `Session:` line is a declaration. Harnesses that can sign or hash
session metadata may add a `Session-Proof:` header beside `Session:`; it is
recorded as a declaration too, and `check-handoff.sh` does not prove identity
or forward authorship from it. The remaining gap is listed in
[`guardrails.md`](./guardrails.md) and [`compatibility.md`](./compatibility.md).

| Role | Session requirement |
| --- | --- |
| Captain | May share with Builder; closes from report artifacts |
| Builder | May share with Captain after brief |
| Gauntlet | May share with Builder/author |
| Inspector | Fresh session; never author |
| Sentinel | Fresh session when reviewing a change; never author |
| Scout | Fresh session, clean environment; not the author |
| Scribe | May share with Builder; ownership explicit |
| Dispatcher | Fresh enough for the release check; human gate |

## Stop hook and exit codes (Claude Code recipe)

`scripts/verify.sh` keeps its exit codes unchanged: `0` passed (including
skipped checks reported under `NOT PROVEN:`), `1` failed, `2` usage/unknown
`--only`. Host CI may depend on them.

Claude Code's hooks documentation (checked 2026-12-19 at
<https://code.claude.com/docs/en/hooks>) says a `Stop` hook that exits `2` blocks
the stop and feeds stderr back to the agent; other harnesses need their own
confirmation before using this recipe. `scripts/stop-hook.sh` is the sample
wrapper: it runs `verify.sh`, and on failure prints the output to stderr and
exits `2` for the first two attempts. On the third failure it escalates to
stderr and exits `0` so the three-attempt cap stops the loop. A pass clears the
counter (`.crew/stop-hook.attempts`, git-ignored). The hook is opt-in and never
written into harness settings by the crew.

## Harness recipes (optional)

These are harness settings a host may configure; they are not crew scripts and
the crew never claims they are enforced.

- **Claude Code deny rules** (backs up guardrails §2–3): deny reads of `.env` and
  secret files, `git reset --hard`, `git clean`, and merging pull requests in
  permission settings. Deny rules are a backup to the human gates, not a
  replacement.
- **Sandbox and cloud settings** (backs up §2, §3, §8): fail closed when the
  sandbox is unavailable, restrict network access, keep real secrets out of
  agent environment variables, and set a spend limit. Dependency tests run
  third-party code, so tool permissions alone do not protect secrets.
- **Acceptance-test protection** (backs up §4, §7): deny agent edits to
  `tests/acceptance/` so a change cannot make itself pass by rewriting its
  acceptance test. The human owner reviews those tests first; CODEOWNERS adds
  the ownership gate where the provider supports it.
- **Stop hook** (backs up §5): run `scripts/stop-hook.sh` on `Stop` so a failing
  `verify.sh` feeds back through exit `2` with the three-attempt cap.
- **Pre-commit hook** (backs up §5): `scripts/install-hooks.sh` runs `verify.sh`
  locally; `--no-verify` can bypass it, so CI remains the merge gate.

## Two paths for fresh-session roles

**Sub-agent-capable path.** When the harness can start a fresh sub-agent or
session, use it for Inspector, Sentinel and Scout. The current session passes the
brief, the reports, the artifact path and the acceptance command; the fresh
session writes its artifact and runs `scripts/check-handoff.sh`. If the harness
cannot start the next role automatically, the current session still writes the
handoff artifact instead of asking the human to choose a role.

**Manual-handoff path.** When the harness cannot start a fresh sub-agent or
session, the producer does not claim the task is done. It writes one pending
handoff per independent role at
`.crew/tasks/<task>/handoffs/<NN>-<role>.md` from
`agents/prompts/session-handoff.md` — two-digit order such as
`01-inspector.md`, `02-sentinel.md`, `03-scout.md` — in the same step as its
report and assembly log, then prints one banner:

```
[crew] INCOMPLETE — 2 handoff(s) pending. Forward .crew/tasks/<task>/handoffs/01-inspector.md to a fresh session; task is not complete until handoffs are cleared and Captain closeout is recorded.
```

The user forwards the file (or its `## Prompt` block) verbatim into a fresh
session. That session reads it first, performs the role, writes the report, runs
`check-handoff.sh`, marks `Status: cleared` with a `Cleared:` line, and either
starts the next independent role (as a sub-agent or a new handoff) or writes a
`captain` closeout handoff if the Captain session is not available. The Captain
consumes all reports, writes `report.md`, updates `assembly.md`, runs
`check-closeout.sh`, and clears the handoff. Cleared files stay for audit until
closeout; any `Status: pending` file fails `check-closeout.sh` and is surfaced
under the `closeout` check in `verify.sh`. Clearing records the hand-off, not the
identity of the executing session.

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
   acceptance command; with the manual-handoff path, the user forwards the
   handoff file's `## Prompt` block instead.
3. The role writes its report in the same folder and runs `check-handoff.sh` on
   it before handing off.
4. The Captain writes `report.md` and the closing assembly row in the same step,
   clears every handoff, and runs `check-closeout.sh`.

`.crew/` is git-ignored scratch: it survives context loss on one machine, not a
clone. A decision that must survive goes to the host's `docs/decisions/`; the
optional durable report export is `docs/reports/<task>.md`.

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
