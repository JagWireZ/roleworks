<!-- crew-skill
owner: scribe
stacks: any
-->

# Write a tutorial

Scope: write a task-oriented tutorial with prerequisites, a success signal and a
recovery step. Not in scope: enumerating every option (that is `reference-docs`)
or explaining architecture (`concept-explanation`).
Owner role: Scribe.

## Inputs

- One concrete task a new user can finish in a short session.
- The prerequisites: tools, versions, accounts, starting state.
- The commands that actually work, and the expected observable result.

## Steps

1. State the outcome, prerequisites and starting state at the top. One task per
   tutorial; link related tutorials instead of branching.

2. Write numbered steps with exact copy-pasteable commands and the expected
   output after each meaningful step.

3. State the success signal — what the user sees or runs to know it worked.

4. Add a recovery step for the most likely failure: wrong version, missing
   prerequisite, port in use, command not found — the fix and how to continue.

5. Follow the tutorial from a clean starting state, fix any step that needed
   guessing, and run the docs check:

   ```bash
   ./scripts/verify.sh --only docs; echo "exit=$?"
   ```

## Done when

- A clean run reaches the success signal and the observed output is quoted.
- Prerequisites and the recovery step are present and accurate.
- `./scripts/verify.sh --only docs` exits `0`.
