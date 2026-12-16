# 0015. Fresh-session roles and the handoff fallback

- Status: accepted
- Date: 2026-12-16

## Context

Inspector was already a fresh session, but Sentinel could approve a change it
authored and Scout shared the author's session and environment, contaminating the
first-time-user perspective. Some harnesses cannot start a fresh
sub-agent/session at all; asking the human to choose the next role broke the
entry rule. Session freshness is also not observable: no command can prove which
session executed a role.

## Decision

Inspector, Sentinel and Scout require a fresh session and are never the author;
Scout also needs a clean environment. Captain, Builder and Gauntlet may continue
in one session; Scribe may share with Builder but shared-file ownership must be
explicit; Dispatcher is fresh enough for the release check and keeps the human
gate. Every role file and `agents/roles/README.md` states its session
requirement. Reports record `Session: fresh | same-session | sub-agent |
forwarded` as a declaration, not proof of execution.

When the harness cannot start a fresh session, the current session writes a
pending handoff per independent role at
`.crew/tasks/<task>/handoffs/<NN>-<role>.md` from
`agents/prompts/session-handoff.md`, updates the report/assembly first, stops that
branch, prints `[crew] INCOMPLETE — N handoff(s) pending...`, and does not claim
the task is done. The user forwards the file (or its `## Prompt` block) into a
fresh session. That session reads it first, performs the role, writes the
artifact, runs `scripts/check-handoff.sh`, and marks `Status: cleared` with a
`Cleared:` line and exit. Cleared files stay for audit until closeout; a pending
handoff fails `scripts/check-closeout.sh`.

## Consequences

- Sentinel and Scout artifacts are reports (`sentinel-report.md`,
  `acceptance-report.md`) using the same evidence/handoff shapes the checks read,
  so role instructions and `check-handoff.sh` cannot disagree.
- A task can pause with an explicit `INCOMPLETE` banner instead of pretending a
  required independent review happened in the author's session.
- Freshness stays a protocol requirement: clearing a handoff records the
  hand-off, not the identity of the executing session. `docs/guardrails.md` §7
  labels it Documented rather than Enforced.
- Cleanup of cleared handoffs happens with the task scratch; they are never
  committed.
