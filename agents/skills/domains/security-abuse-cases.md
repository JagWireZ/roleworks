<!-- crew-skill
owner: gauntlet
stacks: any
-->

# Test security abuse cases

Scope: derive negative and abuse-case tests from the threat model or the change's
trust boundaries. Not in scope: penetration testing against live systems or
testing third-party infrastructure without authorization.
Owner role: Gauntlet.

## Inputs

- The change and its trust boundaries: authentication, authorization, input
  parsing, file paths, serialization, outbound calls.
- Any threat model (`threat-modeling`) or Sentinel findings for the task.
- The existing test runner and fixtures.

## Steps

1. List the abuse cases per boundary: unauthenticated access, wrong tenant or
   role, privilege escalation, injection, path traversal, oversized or malformed
   input, replayed or expired token, verbatim error leakage.

2. Write a negative test for each relevant case that asserts the safe behavior
   (rejection, no data leak, no state change), not just that an exception was
   thrown somewhere.

3. Run the negative tests and quote the result:

   ```bash
   ./scripts/verify.sh --only test; echo "exit=$?"
   ```

4. Confirm at least one test fails when the guard is removed, then restore it and
   rerun.

5. Report any abuse case that cannot be tested locally as not tested, with the
   reason, in `test-report.md`.

## Done when

- Each trust boundary has at least one negative test or a stated reason none
  applies.
- The tests assert safe behavior and fail when the guard is removed.
- `./scripts/verify.sh` exits `0` and unrun cases are named.
