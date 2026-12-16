<!-- crew-skill
owner: gauntlet
stacks: any
-->

# Run a bounded load test

Scope: run a bounded load test against a stated threshold, with teardown and no
shared production target. Not in scope: load-testing production, or reporting a
result with no threshold.
Owner role: Gauntlet.

## Inputs

- The target endpoint or workflow and the expected traffic shape (concurrency,
  duration, payload).
- The stated pass threshold (latency percentile, error rate, throughput).
- A local or disposable target, never production.

## Steps

1. Write the threshold before running: e.g. p95 < 300 ms and error rate < 1% at
   20 concurrent users for 60 seconds.

2. Confirm the target is local or disposable and the run has a hard time limit.
   Never point the test at production or a shared environment.

3. Run the bounded test and capture the summary. Use the project's tool if it
   has one; otherwise a bounded script with a fixed duration.

4. Tear down everything the test started and verify no processes or data remain:

   ```bash
   <teardown command>
   git status --porcelain
   ```

5. Record command, environment, threshold and measured result in
   `test-report.md`; if it exceeded the threshold, report the failure verbatim.

## Done when

- The threshold is stated before the run, and the measured result is compared to
  it, both quoted.
- The target was local or disposable and teardown left the tree clean.
- `./scripts/verify.sh` exits `0`.
