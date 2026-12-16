<!-- crew-skill
owner: scribe
stacks: any
-->

# Write a how-to guide

Scope: write a goal-oriented how-to for one known workflow. Not in scope: a
learning tutorial, or a reference listing that repeats the whole interface.
Owner role: Scribe.

## Inputs

- The goal a reader already knows they want, and their expected starting state.
- The exact commands/steps for the one supported path.
- Links to the reference for options and to concepts for background.

## Steps

1. Put the goal in the title and first line. State assumptions and prerequisites
   concisely, then link the reference rather than repeating it.

2. Give the steps in order for one working path, with exact commands and the
   expected result at each checkpoint.

3. Add a short troubleshooting section for the failures a reader can hit, and
   say how to confirm success at the end.

4. Verify the steps and every command link against the tree; fix anything that
   needs guessing.

5. Run the docs check:

   ```bash
   ./scripts/verify.sh --only docs; echo "exit=$?"
   ```

## Done when

- The steps run end-to-end in the stated starting state and the result is
  quoted.
- The guide links the reference instead of duplicating options.
- `./scripts/verify.sh --only docs` exits `0`.
