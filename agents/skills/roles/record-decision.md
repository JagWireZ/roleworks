<!-- crew-skill
owner: scribe
stacks: any
-->

# Record a decision

Scope: a five-minute ADR for one expensive-to-reverse choice, numbered and
linked from where it applies. Not in scope: reversible choices (a commit message
carries those), implementation, or editing a decision that already happened —
you supersede it with a new number.
Owner role: Scribe.

## Inputs

- The choice, in one sentence, and what it would cost to undo next month.
- `docs/decisions/` and the numbering already in use.

## Steps

1. Check it earns a record: what does reversing it cost — an edit, a rewrite, or
   a migration? Under an hour of edits is a commit message, not an ADR. Record
   the ones nobody can cheaply undo.

2. Take the next number:

   ```bash
   ls docs/decisions | sort | tail -1
   ```

3. Write `docs/decisions/NNNN-short-title.md` with exactly three headings:

   - `## Context` — the constraint that forces a choice now, and what happens if
     nothing is decided.
   - `## Decision` — one sentence, present tense, in the active voice.
   - `## Consequences` — what gets easier, what gets harder, and the **reversal
     cost** in concrete terms ("a config file and one import", not "low").

4. Link it from the thing it governs: the doc, module note, or brief that would
   otherwise have to guess. An unlinked ADR is a diary entry.

5. Never rewrite an accepted decision. Change your mind by recording a new one
   that supersedes it, and say so in the new Context.

## Done when

- `grep -c '^## ' docs/decisions/NNNN-short-title.md` prints `3`.
- The file is numbered after the highest existing record and linked from where it
  applies.
- Consequences states the reversal cost concretely.
