<!-- crew-skill
owner: dispatcher
stacks: any
-->

# Produce a rollback plan

Scope: produce exact rollback commands and the state they restore. Not in scope:
executing the rollback against production, or a vague "revert if needed".
Owner role: Dispatcher.

## Inputs

- The change/release to roll back: commit sha, version, artifact or migration.
- The previous known-good version/tag/schema and how it is reachable.
- Any state the change writes: schema, data, flags, config, cache.

## Steps

1. Identify the rollback unit: revert commit, redeploy previous artifact, flip
   a flag off, down-migration, or restore a snapshot.

2. Write the exact commands in order, including the confirmation step after
   each and the state it returns to (version, schema, data shape).

3. Check whether any step is irreversible (dropped column, deleted data). Mark
   those as needing a human decision and provide the safe alternative or the
   backup requirement.

4. If a disposable copy exists, dry-check the rollback sequence there; otherwise
   mark it untested and say why. Never run it against production.

5. Record commands, target state, validation command and known limits in the
   release notes or `build-report.md`:

   ```bash
   ./scripts/verify.sh; echo "exit=$?"
   ```

## Done when

- Every rollback command is exact and names the state it restores.
- A post-rollback validation command is given, and dry-check status is quoted
  or marked not tested.
- Nothing was executed against production and `./scripts/verify.sh` exits `0`.
