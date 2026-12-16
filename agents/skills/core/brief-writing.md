<!-- crew-skill
owner: captain
stacks: any
-->

# Write a task brief

Scope: turn a request into a brief another agent can execute with no chat
history. Not in scope: doing the work, or restating the request as a chat
summary.
Owner role: Captain.

## Inputs

- The human's request, verbatim.
- The roster (`roster.conf`) and enabled skills (`skills.conf`), or the overlay
  that supplies them.
- The baseline commit and tree state: `git log -1` and `git status --porcelain`.

## Steps

1. Copy `agents/prompts/task-brief.md` to `.crew/tasks/<task>/brief.md` at the
   host root; never edit the template in place.

2. Fill the scope in one sentence, with three lines of **in scope** and three of
   **out of scope**.

3. Name the acceptance command with its expected exit status — the exact command
   whose result ends the task.

4. Resolve the enabled skills for each enabled role from `skills.conf` (plus the
   overlay path when it wins), and copy `model.<role>` or `model.all` from
   `roster.conf`. Write skill names, never "the appropriate skills".

5. Fill **State** from commands run in this session: baseline sha, clean or
   dirty, and the quoted result of `./scripts/verify.sh --only crew`.

6. Confirm the brief is complete before handing it on:

   ```bash
   test -s .crew/tasks/<task>/brief.md
   grep -c '^## ' .crew/tasks/<task>/brief.md
   ./scripts/verify.sh --only crew; echo "exit=$?"
   ```

## Done when

- `.crew/tasks/<task>/brief.md` exists before the first tracked edit.
- The acceptance command is copy-pasteable and names its expected exit status.
- Every enabled role has a row in the **Skills** table; none says "appropriate".
- `./scripts/verify.sh --only crew` exits `0`, or its failure is quoted in State.
