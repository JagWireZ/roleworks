<!-- crew-skill
owner: scribe
stacks: any
-->

# Place a piece of documentation

Scope: decide whether content belongs in an existing page, a new page, or a
link. Not in scope: rewriting unrelated docs or creating a second page that
restates an existing one.
Owner role: Scribe.

## Inputs

- The content to place and its reader (new user, contributor, operator,
  maintainer).
- The current `docs/` tree, its indexes and the contract's layout.
- `docs/conventions.md` (one idea per heading; no second page that is also
  right).

## Steps

1. Search the existing docs for the topic before creating anything:

   ```bash
   grep -rni '<topic>' docs/ README.md | head -20
   ```

2. Match the content type to the page type: a procedure belongs with existing
   how-tos/tutorials, a fact/reference in the reference page, a rationale in the
   ADR or concept page, a rule in the doc that states the rule.

3. If an existing page owns it, edit that page. Create a new page only when no
   page owns the topic and the page would get a single clear idea; add it to
   the index/README link table in the same change.

4. When moving content, remove the old copy and update every relative link to
   it; leave a link only if the old location is still a useful entry point.

5. Run the docs check:

   ```bash
   ./scripts/verify.sh --only docs; echo "exit=$?"
   ```

## Done when

- The content lives in exactly one page, or is linked from the index as a new
  page.
- No duplicate copy remains and every relative link resolves.
- `./scripts/verify.sh --only docs` exits `0`.
