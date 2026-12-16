<!-- crew-skill
owner: builder
stacks: any
-->

# Introduce a change behind a flag

Scope: ship a new or changed path behind a flag with a removal plan. Not in
scope: a permanent flag with no owner, or a flag that hides a secret or changes
defaults for everyone unannounced.
Owner role: Builder.

## Inputs

- The change to guard and the flag name (lowercase, stable, project-prefixed).
- The flag mechanism the project already uses, or a plain config/env read if
  none exists.
- The owner and removal condition for the flag.

## Steps

1. Add the flag with a safe default (usually off) and keep the old path working
   when it is off. Do not read the flag from a committed secret.

2. Add tests for both states — flag off preserves the old behavior, flag on
   exercises the new behavior:

   ```bash
   ./scripts/verify.sh --only test; echo "exit=$?"
   ```

3. Record the flag in `build-report.md` with its name, default, owner, and the
   condition and target for removal (date or release, not "later").

4. Check nothing else reads the flag inconsistently:

   ```bash
   grep -rn '<flag-name>' src/ tests/ | wc -l
   ```

5. Run the gate:

   ```bash
   ./scripts/verify.sh; echo "exit=$?"
   ```

## Done when

- Tests pass with the flag off and on, both quoted with exit `0`.
- The flag name, default, owner and removal condition are in the build report.
- `./scripts/verify.sh` exits `0` and `git status --porcelain` is clean.
