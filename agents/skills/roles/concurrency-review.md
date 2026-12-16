<!-- crew-skill
owner: inspector
stacks: any
-->

# Review concurrency

Scope: look for races, ordering assumptions and lock misuse in a diff. Not in
scope: proving correctness by retrying a test, or rewriting the implementation.
Owner role: Inspector.

## Inputs

- The diff, especially shared state, async/await, threads, workers,
  transactions, locks and queues.
- The tests that exercise concurrent or repeated paths.

## Steps

1. List every shared mutable state, lock, transaction and ordering assumption
   the change introduces or touches.

2. Check for races and lost updates: read-modify-write without atomicity or a
   transaction, check-then-act without a lock, non-idempotent retry.

3. Check async ordering: missing `await`, fire-and-forget callbacks, unhandled
   rejection, assumptions about callback or message order.

4. Check lock discipline: consistent lock order, lock held across I/O, timeout
   or deadlock risk, re-entrancy, and cleanup on the error path.

5. Require deterministic tests for any claim: fake timers, controlled
   scheduling, no sleeps. Run the suite and quote it:

   ```bash
   ./scripts/verify.sh --only test; echo "exit=$?"
   ```

6. Write each finding with `file:line`, the interleaving that fails, and
   `blocking:` or `non-blocking:` in `review.md`.

## Done when

- Every shared state and ordering assumption is listed with its protection or
  gap.
- Each race finding names the failing interleaving and a `file:line`.
- The test run is quoted and the review verdict is explicit.
