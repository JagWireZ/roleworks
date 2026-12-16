<!-- crew-skill
owner: scribe
stacks: any
-->

# Tighten an ADR

Scope: make an ADR's context, decision and consequences something a future
reader can act on. Not in scope: rewriting an accepted decision; supersede it
with a new record instead.
Owner role: Scribe.

## Inputs

- The draft or existing ADR in `docs/decisions/NNNN-short-title.md`.
- The decision's history: constraints, alternatives, and what would reverse it.
- The ADR index in `docs/decisions/0001-record-decisions.md`.

## Steps

1. Keep exactly three headings: `## Context`, `## Decision`,
   `## Consequences` (the index/template may use `###` inside `0001`).

2. Tighten **Context**: the forcing constraint, what happens if nothing is
   decided, and the alternatives that were ruled out and why.

3. Tighten **Decision**: present tense, active voice, one or two sentences that
   say what is chosen and what is out.

4. Tighten **Consequences**: what becomes easier, what becomes harder, and the
   reversal cost in concrete units — files, migrations, a release — not "low".

5. Ensure the record is numbered after the latest, listed in the index, and
   linked from where it applies. Never rewrite an accepted decision; add a
   superseding record and mark the old one superseded.

6. Check shape and links:

   ```bash
   grep -c '^## ' docs/decisions/NNNN-short-title.md
   ./scripts/verify.sh --only docs; echo "exit=$?"
   ```

## Done when

- The ADR has the three headings, is indexed and linked from where it applies.
- Reversal cost is concrete and alternatives/constraints are stated.
- `./scripts/verify.sh --only docs` exits `0`.
