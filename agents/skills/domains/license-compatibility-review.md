<!-- crew-skill
owner: inspector
stacks: any
-->

# Review license compatibility

Scope: reason about transitive license obligations, not just the allow-list
match. Not in scope: legal advice; escalate uncertain obligations to the owner.
Owner role: Inspector, with Sentinel when enabled.

## Inputs

- The diff's dependency or vendored-code changes, and the lockfile.
- The allow-list and policy in `docs/decisions/0003`.
- The license checker (`./scripts/check-licenses.sh`).

## Steps

1. Run the license gate and quote it:

   ```bash
   ./scripts/check-licenses.sh; echo "exit=$?"
   ```

2. For each new or changed dependency, read its SPDX expression and trace the
   transitive path that introduces it; name the path, not just the package.

3. Check obligations beyond the identifier: notice/attribution files, file-level
   copyleft (MPL), `WITH` exceptions, data licenses, vendored code and generated
   code with its own header.

4. Judge compatibility for how the project distributes the code: bundled,
   linked, served over a network, or build-only.

5. Write a verdict per dependency — `ok`, `needs attribution`, `requires owner
   approval` — with the transitive path and reason in `review.md`.

## Done when

- Every new dependency has a verdict, a transitive path and a reason.
- An obligation the allow-list alone would miss is named, not glossed over.
- The license gate result is quoted and the review verdict is explicit.
