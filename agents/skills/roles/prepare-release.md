<!-- crew-skill
owner: dispatcher
stacks: any
-->

# Prepare a release

Scope: notes, a rollback line and an approval log for a verified change, ready for
the human gate. Not in scope: tagging, pushing, publishing or deploying — this
skill stops one step before all four (`docs/guardrails.md` §2).
Owner role: Dispatcher.

## Inputs

- The commit to release, and the last released tag.
- A green gate on that commit: `./scripts/verify.sh`.
- The human who will approve it.

## Steps

1. Confirm the gate on the exact commit, and quote it:

   ```bash
   git log --oneline -1
   ./scripts/verify.sh; echo "exit=$?"
   ```

   Copy the result line from that output, character for character — including the
   counts. `passed 3, skipped 1, failed 0` from an earlier run is not this run's
   result: the counts move with whether `SCOPE_PATHS` is set and which scanners
   are installed. A release note that quotes a run nobody did is the exact failure
   this skill exists to prevent.

   The test count and the commit hash below are copied the same way, from a
   command you ran in this task. A count that came from the last project, the
   last release, or your memory of the suite is not evidence, and it survives
   review because it looks like evidence.

2. Collect what changed, one line per user-visible change:

   ```bash
   git log --oneline <last-tag>..HEAD
   ```

3. Write `docs/releases/<version>.md` with four sections:

   - **Changed** — one line per user-visible change, plain language.
   - **Verification** — the command that was run and its result, not "tests pass".
     Both figures, gate and suite, quoted from that command's output.
   - **Rollback** — the exact command and the state it returns to, e.g.
     `git revert <sha> && ./scripts/verify.sh` or the previous tag. A release with
     no rollback line is not prepared.
   - **Approval** — who, when, and what they approved. Empty until a human says
     yes; never filled in optimistically.

4. Check the notes against the run, mechanically, rather than by re-reading them:

   ```bash
   ./scripts/verify.sh 2>&1 | tail -1
   ./scripts/verify.sh --only test 2>&1 | tail -1
   grep -nE 'passed [0-9]+, skipped [0-9]+, failed [0-9]+' docs/releases/<version>.md
   ```

   The gate line in the third command's output must match the first. If it does
   not, the note is quoting a different run; fix the note, not the memory of it.
   For a suite count, use the parsing command for the stack in
   `agents/skills/stacks/`; a runner that colorizes its summary puts escape codes
   between the label and the number, which makes the grep match nothing — an
   empty quote that then reads as a finished note.

5. Stop at the gate. Tag, push, publish and deploy happen after approval, and the
   approval is a human's, not the release notes' implication.

## Done when

- The notes exist, with a rollback line naming a command and a target state.
- The approval log is either filled by a named human or explicitly empty.
- No tag, push, publish or deploy ran in this task — `git tag` lists nothing new.
