<!-- crew-skill
owner: gauntlet
stacks: any
-->

# Turn a defect into a failing test

Scope: turn a reported defect into a deterministic failing test before the fix
lands. Not in scope: fixing the defect yourself, or writing a test that only
passes after the fix with no failing evidence.
Owner role: Gauntlet, with the Builder for the fix.

## Inputs

- The defect: expected behavior, actual behavior, trigger, environment.
- The file that owns the behavior and its mirrored test path.
- The test runner from `verify.sh`.

## Steps

1. Reproduce the defect with the smallest input that shows it. Record the exact
   command and output.

2. Write a failing test at the mirrored path that asserts the expected behavior,
   not the current wrong result.

3. Run it on the unfixed code and quote the failure:

   ```bash
   ./scripts/verify.sh --only test; echo "exit=$?"
   ```

   It must exit `1`. A test that already passes does not reproduce the defect.

4. Hand the failing test and command to Builder. Keep the test in the suite
   after the fix; it is the regression guard.

5. Rerun on the fixed state and check the tree is clean:

   ```bash
   ./scripts/verify.sh --only test; echo "exit=$?"
   git status --porcelain
   ```

## Done when

- The failing run on unfixed code is quoted with a non-zero exit.
- The same test passes after the fix, quoted.
- `./scripts/verify.sh` exits `0` and the regression test remains in the suite.
