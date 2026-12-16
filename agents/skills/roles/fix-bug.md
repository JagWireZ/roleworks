<!-- crew-skill
owner: builder gauntlet
stacks: any
-->

# Fix a bug

Scope: one reproducible defect, from a failing reproduction to a fix whose
regression test would have caught it. Not in scope: refactoring the defect did
not require, fixing by deleting the assertion, or "fixing" a suspicion you could
not reproduce.
Owner role: Builder, with the Gauntlet for the reproduction.

## Inputs

- The defect: what happens, what should happen, and how to trigger it.
- The declared paths this fix may touch.
- A suite that covers the area, or the exact command that triggers the defect.

## Steps

1. Reproduce before touching the fix, at the mirrored test path:

   ```bash
   ./scripts/verify.sh --only test; echo "exit=$?"
   ```

   Quote the failure. A defect you cannot reproduce is a suspicion: stop, hand it
   back with the commands you tried.

2. Name the cause in one sentence — "the accumulator starts from the first
   element, so an empty list never gets a value", not "sum is broken". A fix you
   cannot explain in a sentence is a guess with a green test.

3. Fix the cause, inside the declared paths, and keep the reproduction as a
   regression test. Do not weaken a neighbouring test to get green.

4. Prove the regression test catches the defect: put the unfixed file back, run
   the test, watch it fail, restore the fix:

   ```bash
   git stash -- src/            # or: git checkout <unfixed-commit> -- src/<file>.ts
   ./scripts/verify.sh --only test; echo "exit=$?"   # 1
   git stash pop
   ```

5. Run the gate and commit one line that names the cause.

## Done when

- The failure is quoted from the unfixed state, and the same test passes after
  the fix — both runs, not a summary of them.
- The regression test stays in the suite and fails without the fix.
- `./scripts/verify.sh` exits `0`; `git status --porcelain` is clean.
