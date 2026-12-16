<!-- crew-skill
owner: gauntlet
stacks: any
-->

# Triage a flaky test

Scope: diagnose a nondeterministic test and fix its cause rather than retrying
it. Not in scope: disabling or skipping the test, or adding a blanket retry.
Owner role: Gauntlet.

## Inputs

- The test name and the observed failure output, with how often it fails.
- The test file and the sources it exercises.
- The runner command from `verify.sh`.

## Steps

1. Reproduce the flake by running the test repeatedly and recording the failure
   pattern:

   ```bash
   for i in $(seq 1 20); do ./scripts/verify.sh --only test || break; done
   ```

2. Classify the cause: wall-clock/timezone, unseeded randomness, shared state
   or ordering, real network, async race or missing await, port/file collision.

3. Fix the cause in the test or the code — inject a clock, seed randomness,
   isolate fixtures, await the condition, use a unique temp path — do not add
   retries or sleeps as the fix.

4. Prove stability with the same loop and a clean tree:

   ```bash
   for i in $(seq 1 20); do ./scripts/verify.sh --only test || break; done
   git status --porcelain
   ```

5. If the cause is a real product race, report it under `fix-bug` rather than
   loosening the test.

## Done when

- The failure cause is named in one sentence and the fix addresses it.
- Twenty consecutive runs pass, quoted, with no retry or skip added.
- `./scripts/verify.sh` exits `0`.
