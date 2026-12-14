# 0012. Every prompt is a task, and the gate is mechanical

- Status: accepted
- Date: 2026-12-14

## Context

`0010` made a plain request enter as Captain, and `0011` made the review come
back through it. Both rules live in the host-owned `AGENTS.md` and are only as
strong as the session that chooses to follow them.

A host run showed the failure. A prompt asked for a simple presidents page; the
session read `AGENTS.md`, judged the change small, edited four tracked files,
ran the checks itself, and reported done. No `brief.md`, build report, review or
assembly log existed. `verify.sh` stayed green apart from a pre-existing license
failure, because every check it runs reads an artifact that was never written or
a file that was never changed. The contract said "every request goes through the
Captain first" and nothing made skipping it visible.

## Decision

Every prompt — feature, bug, refactor, question, review, one-line fix, docs edit
— opens a task through the Captain, and size is not an exemption. The host
contract states the gate in order: the brief before the first tracked-file edit,
a checked build report, an independent review, and the Captain's closing row.

`scripts/check-task.sh`, run as the `task` check in host mode, fails when tracked
product files differ from `HEAD` and no open `.crew/tasks/*/brief.md` exists. A
brief is open until its `assembly.md` carries a Captain decision row. The crew
folder, the overlay, `.crew/` scratch, and the files the installer writes
(`AGENTS.md`, `roster.conf`, `scripts/verify.sh`, `.gitignore`, `.gitmodules`)
are outside the gate: hiring and configuring the crew precedes the first task.

## Consequences

- A session that edits around the team can no longer get a green gate on that
  working tree; the failure names the changed paths and the missing artifact.
- The check cannot see a chat prompt or committed history. A prompt that changes
  nothing, and a brief written after the fact, remain unobservable; the bypass is
  narrower, not closed. The guardrail says which half is Enforced.
- `.crew/` is git-ignored scratch, so a clean checkout in a pipeline passes. The
  gate bites locally and in the opt-in pre-commit hook, where the working tree
  is present.
- The check ships in the crew folder, so moving the pin adds it. The host-owned
  `AGENTS.md` still needs a hand edit for the routing-gate wording; under `0.x`
  that is a **Breaking** change, recorded in the `Unreleased` notes.
- The Captain's always-loaded set grows by the lines added to `AGENTS.md`,
  `CREW.md` and `docs/guardrails.md`; `docs/context-budget.md` carries the new
  counts.
