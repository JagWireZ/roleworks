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

## Steps

1. Answer four questions, in this order, nothing else:

   - **Scope** — what is in this task and what is deliberately out. One line each.
   - **State** — what is done, what is not, with commit hashes for anything landed
     and paths for anything half-done. Any count or result in the State line (test
     totals, check counts) is copied from a command run in this task; a number
     carried over from another project or an earlier run is a false statement
     about the work the next agent is inheriting.
   - **Artifact** — the plan, diff, test report or review notes, by path
     (`docs/guardrails.md` §6).
   - **Next check** — the exact command to run next and the result it must
     produce.

2. Put skipped checks in the State line. "Not run" is a fact about the state, and
   omitting it is how the next agent inherits a false assumption.

3. Write the artifact to the task folder, `.crew/tasks/<task>/` at the host root:
   `brief.md`, `build-report.md`, `test-report.md`, `review.md` or
   `acceptance-report.md` (`docs/guardrails.md` §6). The folder is scratch —
   git-ignored, never committed, lost on a clone — so nothing extra is committed
   for the handoff; a durable decision goes to the host's `docs/decisions/`.

4. Run `bash <crew_dir>/scripts/check-handoff.sh <report>` on the written report
   before handing off. It must exit 0: `Verdict:`, `exit=<n>`, `Not run:` and the
   artifact path are all present. Then send the closing message.

## Done when

- The message, on its own, lets a fresh agent run the next command without asking
  a single question.
- It names the exact command and the expected result, not "run the tests".
- Anything not run, not verified, or assumed is stated.
