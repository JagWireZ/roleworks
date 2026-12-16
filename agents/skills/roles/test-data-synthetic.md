<!-- crew-skill
owner: gauntlet
stacks: any
-->

# Generate synthetic test data

Scope: create fixtures with synthetic data only — no real people, customer
records, credentials or production data. Not in scope: anonymizing a
production dump, or downloading real data from an external service.
Owner role: Gauntlet.

## Inputs

- The shape of the data the code under test expects.
- The project's existing fixture conventions and locations.
- The guardrail against real data (`docs/guardrails.md` §3).

## Steps

1. Derive the fields and constraints from the schema or types. Note which
   fields are identifiers, personal data or credentials.

2. Generate values with reserved/fake domains and obvious placeholders:
   `example.invalid`, `555-01xx`, sequential ids, deterministic seeds.

3. Check the fixture contains no real-looking secrets or personal data:

   ```bash
   grep -rnE '(AKIA|BEGIN PRIVATE KEY|password=|@(gmail|yahoo)\.com)' tests/ || true
   ```

4. Keep fixtures deterministic: no timestamps read from the clock, no random
   values without a fixed seed, no network fetch during tests.

5. Run the tests that use the fixture and confirm they are stable:

   ```bash
   ./scripts/verify.sh --only test; echo "exit=$?"
   ```

## Done when

- Every fixture is synthetic and deterministic; no real data or secrets appear.
- The secrets grep finds nothing in the new fixtures.
- `./scripts/verify.sh --only test` exits `0` on two consecutive runs.
