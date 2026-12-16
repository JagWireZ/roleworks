<!-- crew-skill
owner: any
stacks: any
-->

# Author a skill

Scope: add a skill to the tiered library with its header, catalog row, host
toggle and a runnable check. Not in scope: project-specific overrides (that is
`overlay-authoring`) or editing an existing skill's meaning without a catalog
update.
Owner role: any.

## Inputs

- The outcome in one sentence and the role that owns it.
- The tier: `core/` (all roles), `roles/` (role craft), or `domains/`
  (compliance or specialty expertise).
- The catalog in `agents/skills/README.md` and the validator in
  `scripts/check-crew.sh`.

## Steps

1. Create `agents/skills/<tier>/<verb-noun>.md` with the header:

   ```markdown
   <!-- crew-skill
   owner: <role from agents/roles/, or any>
   stacks: any
   -->
   ```

2. State scope and non-goals in the first lines, then **Inputs**, numbered
   **Steps** with exact commands, and **Done when** with a command that can fail.

3. Add a row to the catalog table in `agents/skills/README.md`:

   `| `<name>` | <tier> | <owner role> | <trigger> | Draft | Draft |`

4. Add its toggle to the installer default in `agents/templates/skills.host.conf`
   (`<name>=on` or `<name>=off`; see `docs/crew-config.md`).

5. Run the documentation and configuration checks:

   ```bash
   ./scripts/verify.sh --only docs; echo "exit=$?"
   ./scripts/verify.sh --only selftest; echo "exit=$?"
   ```

## Done when

- The skill has a `crew-skill` header with non-empty `owner:` and `stacks:`.
- `grep -c '`<name>`' agents/skills/README.md` prints at least `1`.
- `./scripts/verify.sh --only docs` and `--only selftest` exit `0`.
- A host that enables the skill in `skills.conf` passes `--only crew`.
