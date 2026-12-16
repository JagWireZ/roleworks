<!-- crew-skill
owner: captain
stacks: any
-->

# Ask the blocking question

Scope: turn an ambiguous request into the one blocking decision and the ADR path
that should record it. Not in scope: a questionnaire, or deciding the answer on
the human's behalf.
Owner role: Captain.

## Inputs

- The request, and the places it is ambiguous: scope, acceptance, data, policy,
  ownership.
- `docs/decisions/` and its next free number.

## Steps

1. List every ambiguity you found. Mark each as blocking (work cannot start or
   would be a guess) or non-blocking (a reversible assumption).

2. Keep exactly one blocking question — the earliest one the work depends on.
   If another decision is also necessary, note it as blocked behind the first.

3. Put the non-blocking assumptions in the brief's **State** section as
   assumptions, so a reviewer can challenge them.

4. Frame the blocking question with two or three options, one recommendation,
   and the concrete cost of each.

5. Name the ADR path that will record the answer (`docs/decisions/NNNN-...`) and
   stop until the human answers.

6. Check the brief carries both the assumptions and the blocker:

   ```bash
   grep -nE 'Assumption|Decision needed' .crew/tasks/<task>/brief.md
   ```

## Done when

- Exactly one blocking question is asked, with options, a recommendation and an
  ADR path.
- Every other uncertainty is recorded as an assumption in the brief, not asked
  as a second question.
- `./scripts/verify.sh --only crew` exits `0`; no code changed for a guessed
  answer.
