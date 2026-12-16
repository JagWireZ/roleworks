<!-- crew-skill
owner: scribe
stacks: any
-->

# Verify docs mechanically

Scope: check commands, paths and links in documentation against the tree. Not
in scope: rewriting prose, or running destructive commands a doc quotes.
Owner role: Scribe.

## Inputs

- The changed docs pages and the commands, paths and links they quote.
- The repository tree and the project's docs checker
  (`./scripts/verify.sh --only docs`).

## Steps

1. Extract from the changed docs every inline command, file path and relative
   link.

2. For each path and link, confirm it exists in the tree:

   ```bash
   test -e <path> && echo "ok <path>" || echo "MISSING <path>"
   ```

3. For each quoted command, run the safe, read-only form (or `--help`,
   `--dry-run`, `--list` when the real command would mutate state) and compare
   its behavior to the doc. Never run a destructive or outward-facing command
   to check docs; mark it verified-by-reading or not run with the reason.

4. For each config key or flag, confirm it exists in the code or `--help`
   output:

   ```bash
   grep -rn '"<key>"' scripts/ src/ 2>/dev/null | head
   ```

5. Run the docs check and record any command marked not run in the report:

   ```bash
   ./scripts/verify.sh --only docs; echo "exit=$?"
   ```

## Done when

- Every command, path, config key and relative link in the changed docs is
  verified or explicitly marked not run with the reason.
- Broken links and stale paths are fixed in the doc, not the tree.
- `./scripts/verify.sh --only docs` exits `0`.
