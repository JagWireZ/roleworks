<!-- crew-skill
owner: builder
stacks: any
-->

# Add a reversible migration

Scope: add a schema or data migration with a forward path and an explicit
rollback path, tested on a disposable copy. Not in scope: running it against
real data (a human gate), or a one-way destructive change with no recovery.
Owner role: Builder.

## Inputs

- The datastore and schema as they are, and the target change.
- The project's migration tool or the exact SQL/script route it uses.
- A local or disposable datastore for the test.

## Steps

1. Write the forward migration and the rollback in the same change. Name the
   rollback command explicitly; "restore a backup" is not a rollback step.

2. Make the migration idempotent or guarded where the tool allows, and backfill
   data in bounded batches so a retry cannot double-apply.

3. Run forward, then rollback, then forward again on the disposable datastore:

   ```bash
   <migrate-up command>; echo "exit=$?"
   <migrate-down command>; echo "exit=$?"
   <migrate-up command>; echo "exit=$?"
   ```

4. Add or update a test that asserts the new schema or data shape, and run the
   suite:

   ```bash
   ./scripts/verify.sh --only test; echo "exit=$?"
   ```

5. Record the exact rollback command and the state it restores in
   `build-report.md`. Do not run the migration against real data — that is a
   human gate (`docs/guardrails.md` §2).

## Done when

- Forward, rollback and re-apply all exited `0` on the disposable datastore,
  quoted.
- The rollback command and restored state are written in the build report.
- `./scripts/verify.sh` exits `0` and no real-data migration was run.
