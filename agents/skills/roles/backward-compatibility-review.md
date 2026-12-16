<!-- crew-skill
owner: inspector
stacks: any
-->

# Check backward compatibility

Scope: check whether a change breaks existing callers, configuration or stored
data. Not in scope: redesigning the API; report the break with a location.
Owner role: Inspector.

## Inputs

- The diff and the contract files it changes: exported types, routes, CLI,
  schemas, migrations, config/env keys.
- The in-repo callers and tests, and any recorded compatibility policy.
- The previous release tag or base commit.

## Steps

1. List every changed interface: function signature, HTTP/CLI contract, config
   key, stored schema, event payload.

2. For each, search the repository for callers and persisted references:

   ```bash
   grep -rn '<old-name>' src/ tests/ docs/ || true
   ```

3. Classify each change as compatible (additive/optional) or breaking
   (removed/renamed/retyped/required/new default), and name what breaks.

4. Check stored data: does the change need a migration, backfill or dual-read
   window? A migration with no rollback is a blocking finding.

5. Run the existing suite to catch callers the grep missed, and write findings
   with `file:line` and a verdict in `review.md`:

   ```bash
   ./scripts/verify.sh --only test; echo "exit=$?"
   ```

## Done when

- Every changed interface has a compatible/breaking verdict and the affected
  callers are named.
- Any stored-data break names the migration and rollback requirement.
- The test run is quoted and the review verdict is explicit.
