<!-- crew-skill
owner: scribe
stacks: any
-->

# Explain a concept or decision

Scope: explain architecture or a decision without turning it into a procedure.
Not in scope: how-to steps, reference tables, or documenting behavior that does
not exist.
Owner role: Scribe.

## Inputs

- The concept or decision and the reader's prior knowledge.
- The source of truth: code, an ADR, or the system's actual design.
- Related how-to and reference pages to link.

## Steps

1. State what the concept is and why it exists in the first paragraph.

2. Explain the context and constraints that shaped it; describe the structure or
   flow plainly, with one diagram only if it helps.

3. State the trade-offs and what the choice makes harder, plus alternatives
   rejected and why. Link the ADR when one records the decision.

4. Link the how-to or reference a reader uses next; keep imperative steps out of
   the explanation.

5. Run the docs check:

   ```bash
   ./scripts/verify.sh --only docs; echo "exit=$?"
   ```

## Done when

- The page explains why and what, not a procedure, and matches the code.
- Trade-offs and alternatives are stated in concrete terms.
- `./scripts/verify.sh --only docs` exits `0`.
