<!-- crew-skill
owner: gauntlet
stacks: any
-->

# Derive an edge-case matrix

Scope: derive boundary and failure cases from the acceptance criteria and test
them. Not in scope: testing internals the criteria do not promise, or adding
tests that cannot fail.
Owner role: Gauntlet.

## Inputs

- The brief's acceptance criteria.
- The Builder's diff and the inputs each changed path accepts.
- The project's test runner discovered by `verify.sh`.

## Steps

1. For each criterion, list the boundary classes: empty, one, many,
   minimum/maximum, wrong type, malformed input, missing dependency, timeout,
   permission denied, concurrent call, retry.

2. Turn only the meaningful classes into cases; delete cases the contract
   explicitly excludes and say why.

3. Write each case at the mirrored test path (`tests/...`), asserting the
   observable result and naming the class in the test name.

4. Run the new cases and quote the result:

   ```bash
   ./scripts/verify.sh --only test; echo "exit=$?"
   ```

5. Confirm at least one new case can fail by breaking the guarded behavior
   temporarily, then restore it and rerun:

   ```bash
   ./scripts/verify.sh --only test; echo "exit=$?"
   git status --porcelain
   ```

## Done when

- The report lists the criterion each case derives from and the boundary class.
- A case that cannot fail was deleted, not kept.
- `./scripts/verify.sh --only test` exits `0` on the final state, quoted.
