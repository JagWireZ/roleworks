<!-- crew-skill
owner: any
stacks: any
-->

# Hand off a task

Scope: transfer a task between roles so the next agent continues with no chat
history. Not in scope: redoing the work, summarizing the conversation, or leaving
notes the repository has to carry.
Owner role: any, at the end of its part.

## Inputs

- The task's scope, current state, artifact produced, and the next check to run.
- Whether the next role needs a fresh session (Inspector, Sentinel, Scout) and
  whether this harness can start one.

## Steps

1. Answer four questions, in this order, nothing else:

   - **Scope** — what is in this task and what is deliberately out. One line each.
   - **State** — what is done, what is not, with commit hashes for anything landed
     and paths for anything half-done. Any count or result in the State line (test
     totals, check counts) is copied from a command run in this task; a number
     carried over from another project or an earlier run is a false statement
     about the work the next agent is inheriting.
   - **Artifact** — the plan, diff, test report, risk report, acceptance report
     or review notes, by path (`docs/guardrails.md` §6).
   - **Next check** — the exact command to run next and the result it must
     produce.

2. Put skipped checks in the State line. "Not run" is a fact about the state, and
   omitting it is how the next agent inherits a false assumption.

3. Write the artifact to the task folder, `.crew/tasks/<task>/` at the host root:
   `brief.md`, `build-report.md`, `test-report.md`, `review.md`,
   `acceptance-report.md`, `sentinel-report.md`, the Captain's closeout
   `report.md`, or a pending handoff under `handoffs/<NN>-<role>.md`
   (`docs/guardrails.md` §6). The folder is scratch — git-ignored, never
   committed, lost on a clone — so nothing extra is committed for the handoff; a
   durable decision goes to the host's `docs/decisions/`. The optional durable
   export of `report.md` is `docs/reports/<task>.md` via
   `bash <crew_dir>/scripts/export-report.sh <task>`.

4. Run `bash <crew_dir>/scripts/check-handoff.sh <report>` on the written report
   before handing off. It must exit 0: `Verdict:`, `exit=<n>`, `Not run:` and the
   artifact path are all present, and any evidence table uses only `Passed`,
   `Failed` or `Skipped`. Then send the closing message.

5. If the next role needs a fresh session and this harness cannot start one,
   write a pending handoff at `.crew/tasks/<task>/handoffs/<NN>-<role>.md` from
   `agents/prompts/session-handoff.md` with `Status: pending`, the inputs,
   artifact, command and a self-contained `## Prompt` block, then print
   `[crew] INCOMPLETE — N handoff(s) pending. Forward <path> to a fresh session;
   task is not complete until handoffs are cleared and Captain closeout is
   recorded.` Do not claim the task is done. The next session clears it with
   `Status: cleared` and a `Cleared:` line only after writing the artifact and
   passing `check-handoff.sh`.

6. While the task is open beyond the brief, run targeted checks
   (`./scripts/verify.sh --only <check>`); full `verify.sh` is the closeout gate
   and its `closeout` check fails by design until `report.md` and the Captain
   closing row exist.

## Done when

- The message, on its own, lets a fresh agent run the next command without asking
  a single question.
- It names the exact command and the expected result, not "run the tests".
- Anything not run, not verified, or assumed is stated.
- A fresh-session role either ran in its own session or has a pending handoff
  with the `INCOMPLETE` banner.
