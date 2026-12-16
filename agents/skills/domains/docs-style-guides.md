<!-- crew-skill
owner: scribe
stacks: any
-->

# Choose and apply a docs style guide

Scope: pick a house style (Google Developer Documentation Style Guide,
Microsoft Writing Style Guide, IBM Style, Chicago, AP), record the choice, and
apply it. Not in scope: rewriting content for style at the expense of accuracy.
Owner role: Scribe.

## Inputs

- The docs that need a style, and their audience (developer, operator, end
  user).
- Existing style rules in `docs/conventions.md` or a recorded decision.

## Steps

1. Check whether a style is already recorded in `docs/`; if so, apply it and
   stop choosing. Never introduce a second house style.

2. If none exists, pick one that fits the audience: a developer style for API
   and CLI docs, the organization's existing style if it has one. Record the
   choice in `docs/decisions/NNNN-docs-style.md` with Context, Decision and
   Consequences.

3. Apply the mechanical rules to the touched pages: heading case, second
   person, active voice, sentence length, code formatting, product naming, and
   list punctuation.

4. Fix broken or inconsistent examples rather than restyling code.

5. Check links and docs invariants:

   ```bash
   ./scripts/verify.sh --only docs; echo "exit=$?"
   ```

## Done when

- Exactly one house style is recorded, with a link from the docs page it
  governs.
- The touched pages follow its rules and no accuracy was traded for style.
- `./scripts/verify.sh --only docs` exits `0`.
