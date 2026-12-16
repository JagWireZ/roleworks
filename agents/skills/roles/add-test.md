<!-- crew-skill
owner: gauntlet
stacks: any
-->

# Add a test for existing behavior

Scope: cover behavior that already ships and has no test, and prove the test can
fail. Not in scope: changing the behavior to suit the test (that is `fix-bug` or
`add-feature`), asserting internals, or keeping a test that passes with the
behavior removed.
Owner role: Gauntlet.

## Inputs

- The behavior, in one sentence, and the file that owns it.
- The suite's conventions: `src/a/b.ts` is tested by `tests/a/b.test.ts`
  (`docs/conventions.md`), and the runner is whatever `verify.sh` discovers.

## Steps

1. Check the claim that nothing covers it:
   `grep -rn "<the behavior's name>" tests/` — if a test already pins it, this
   task is a duplicate, not coverage.

2. Write the test at the mirrored path. Assert the observable result, not calls
   into internals; one behavior per test, with a name that reads as a sentence.

3. Run it against unmodified code:

   ```bash
   ./scripts/verify.sh --only test; echo "exit=$?"
   ```

   It must pass. If it fails, the behavior is not what you believed — that is a
   bug to reproduce and report (`fix-bug`), not a test to bend.

4. Prove it can fail. Temporarily remove the behavior — delete the guard line,
   flip the branch, return the constant — then:

   ```bash
   ./scripts/verify.sh --only test; echo "exit=$?"   # must be 1
   git checkout -- src/<file>.ts
   ```

   A test that passes here tests nothing and is deleted
   (`docs/conventions.md`), not kept for the coverage number.

5. Run the gate and commit one line.

## Done when

- The new test passes on unmodified code — quoted.
- With the behavior reverted, the same test fails — quoted.
- `./scripts/verify.sh` exits `0` and `git status --porcelain` is clean.
