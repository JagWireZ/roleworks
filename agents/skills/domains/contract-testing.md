<!-- crew-skill
owner: gauntlet
stacks: any
-->

# Verify a provider/consumer contract

Scope: test that a provider and its consumers agree at the contract boundary.
Not in scope: testing the provider's internal implementation details.
Owner role: Gauntlet.

## Inputs

- The contract artifact: OpenAPI/schema file, exported type, message schema or
  CLI spec.
- The provider implementation and the in-repo or external consumer(s).
- The existing test runner and any contract test tool the project uses.

## Steps

1. Identify the boundary: request/response shapes, status codes, required
   fields, error envelope, event schema.

2. Write or run the contract check on the provider side against the contract
   artifact, and on the consumer side against a provider fixture or stub.

3. Cover at least one compatible case, one additive change, and one breaking
   case the contract says must be rejected.

4. Run the contract tests:

   ```bash
   ./scripts/verify.sh --only test; echo "exit=$?"
   ```

5. Record in `test-report.md` what boundary was verified and any consumer that
   was not tested because it lives outside the repository.

## Done when

- The report names the contract artifact and both sides tested.
- Provider and consumer tests pass, quoted, and a deliberate mismatch fails.
- `./scripts/verify.sh` exits `0`.
