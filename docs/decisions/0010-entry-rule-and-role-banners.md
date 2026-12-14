# 0010. Entry rule and role banners

- Status: accepted
- Date: 2026-12-14

## Context

The scaffold said roles are "assigned, never assumed" and told an agent to ask
which role it was when the human did not name one. In a hired project that is the
common case: a person types the change they want, with no role in the sentence.
The result was a prompt answered with a question, or a brief written and the
session stopped, so one task took four hand-started sessions.

The hiring model already says work enters through the Captain
([`0009`](./0009-hiring-as-a-pinned-crew.md)). The shipped contract contradicted
it, and nothing in the suite noticed, because no check read the trigger.

## Decision

A request in a hired project starts with Captain, and the agent does not ask
which role it is. One session may be Captain and then Builder for the same
request when the request asks for the change. It may never be Inspector for the
change it wrote: the review starts in a fresh session.

Each handoff announces itself in one line,
`[crew] <role> — <what it does> → <artifact>`, and the same rows are kept in
`.crew/tasks/<task>/assembly.md`. The line is narration, not evidence: an exit
status in it is copied from a command that ran, and it does not replace the
report's `exit=` line.

`scripts/selftest.sh` asserts that the hired `AGENTS.md` carries the entry rule,
the continuation, the banner and the assembly log, and that the "ask which role
you are" sentence is gone.

## Consequences

- A first task needs one prompt instead of four, and the person starting it does
  not have to know the roster.
- Reviewer independence now rests on one rule: Inspector runs in a fresh session.
  The role floor in `check-crew.sh` still requires an Inspector whenever a
  Builder is enabled, but no command proves who wrote a change.
- The trigger lives in the host-owned `AGENTS.md`, which the installer never
  overwrites. Every existing host must hand-edit that file; under `0.x` that is a
  **Breaking** change ([`compatibility.md`](../compatibility.md)), recorded in the
  `0.11.0` upgrade notes.
- The banner and log are **Documented**, not Enforced. `check-handoff.sh` reads
  the report's four slots, not the banner, so no check fails when a run omits it.
- The change adds lines to the always-loaded set: scaffold 135 → 142, Captain's
  set 544 → 561 ([`context-budget.md`](../context-budget.md)).
