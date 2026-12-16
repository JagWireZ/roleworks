<!-- crew-skill
owner: any
stacks: any
-->

# Escalate a blocking decision

Scope: surface one blocked decision to the human with options, a recommendation
and the ADR path that should record it. Not in scope: deciding policy for the
human, or writing an ADR before the human answers.
Owner role: any.

## Inputs

- The decision that blocks the task, in one sentence.
- What happens if nothing is decided, and what is reversible.
- The next free number in `docs/decisions/`.

## Steps

1. State the single blocking question. If more than one decision blocks the
   task, escalate the first and list the others as blocked behind it.

2. Present two or three options with the concrete cost, risk and reversal cost
   of each.

3. Give one recommendation and the reason it wins.

4. Name the ADR that should record the choice:

   ```bash
   ls docs/decisions 2>/dev/null | sort | tail -1
   ```

   Use the next number in `docs/decisions/NNNN-<short-title>.md`; do not write
   the record until the human answers.

5. Stop and wait. Record the question in the brief's **State** section so the
   next agent inherits the blocker rather than guessing:

   ```bash
   grep -n 'Decision needed' .crew/tasks/<task>/brief.md
   ```

## Done when

- One question, at least two options, one recommendation and one ADR path are in
  the message.
- No policy was invented and no config or code that depends on the answer was
  changed.
- The brief names the blocker and `./scripts/verify.sh` still reports its
  current state honestly.
