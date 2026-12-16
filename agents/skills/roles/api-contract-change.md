<!-- crew-skill
owner: builder
stacks: any
-->

# Change an API contract

Scope: change an API contract with explicit compatibility notes and updates to
every in-repo consumer. Not in scope: silently breaking callers, or adding a
versioning scheme the project does not use.
Owner role: Builder.

## Inputs

- The contract: OpenAPI/schema file, exported types, route definitions or CLI
  interface.
- The consumers in the repo: code, tests, fixtures, docs, generated clients.
- The project's compatibility or deprecation policy, if one is recorded.

## Steps

1. Write the compatibility note before editing: list each change as
   **additive** or **breaking**, and name the affected consumers.

2. Update the provider and the contract file together. Keep old fields readable
   during a deprecation when the change is breaking and a migration window
   exists.

3. Update every in-repo consumer, fixture and contract test in the same change:

   ```bash
   grep -rn '<old-field-or-path>' src/ tests/ docs/ || true
   ```

4. Run the contract tests and the gate:

   ```bash
   ./scripts/verify.sh --only test; echo "exit=$?"
   ./scripts/verify.sh; echo "exit=$?"
   ```

5. Put the compatibility note in `build-report.md` and docs the change makes
   stale (that is Scribe's or the brief's declared docs path).

## Done when

- The build report lists every change as additive or breaking, with consumers.
- No stale reference to the old contract remains in `src/` or `tests/`.
- `./scripts/verify.sh --only test` and `./scripts/verify.sh` exit `0`.
