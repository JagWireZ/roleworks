<!-- crew-skill
owner: builder
stacks: any
-->

# Refactor inside a path set

Scope: restructure code inside a declared path set without changing observable
behavior. Not in scope: behavior changes, bug fixes found on the way, or edits
outside the declared paths.
Owner role: Builder.

## Inputs

- The declared path set, approved before any edit.
- A green baseline from `./scripts/verify.sh`.
- The behavior the refactor must preserve.

## Steps

1. Record the baseline and quote it:

   ```bash
   ./scripts/verify.sh; echo "exit=$?"
   ```

2. Name the structural goal in one sentence — "extract the parser into one
   module", not "clean up". If it cannot be stated without changing behavior,
   it is not a pure refactor.

3. Make the change only inside the declared path set. Keep public names stable
   unless the brief authorizes the rename.

4. Run the same checks as the baseline and confirm behavior is unchanged:

   ```bash
   ./scripts/verify.sh; echo "exit=$?"
   SCOPE_PATHS="src/ tests/" ./scripts/verify.sh; echo "exit=$?"
   ```

5. If a test file changed, confirm it still fails when the behavior it pins is
   broken; a test weakened to pass is not a refactor.

## Done when

- Before and after `./scripts/verify.sh` runs are both quoted and exit `0`.
- The diff stays inside the declared path set and changes no observable
  behavior.
- `SCOPE_PATHS="<declared paths>" ./scripts/verify.sh` exits `0` and
  `git status --porcelain` is clean.
