<!-- crew-skill
owner: sentinel
stacks: any
-->

# Audit dependencies

Scope: a verdict per **direct** dependency — need, maintenance, license, risk —
against the allow-list in `docs/decisions/0003`. Not in scope: installing,
upgrading or removing anything (the owner approves every dependency), and
re-scanning the whole tree by hand — `scripts/check-licenses.sh` already covers
transitive dependencies, which is where the surprises live.
Owner role: Sentinel.

## Inputs

- The direct dependency list for the ecosystem in use: `npm ls --depth=0`,
  `pip list --not-required`, `go list -m -f '{{.Path}}' all`, `cargo tree -d`.
- The allow-list and the approval rule in `docs/decisions/0003`, and the stack
  recorded in `docs/decisions/NNNN-stack.md`.

## Steps

1. List what is actually direct:

   ```bash
   npm ls --depth=0
   ```

2. Run the license gate and quote it:

   ```bash
   ./scripts/check-licenses.sh; echo "exit=$?"
   ```

   `0` means every installed package, transitive ones included, is inside the
   allow-list. `1` names each violation — those names are the audit's headline.

3. One row per direct dependency, with four columns and no prose:

   - **Need** — the reason it is here. "It came with the framework" is not a need.
   - **Maintenance** — last release and whether it is still moving. Check the
     registry or repository; "feels maintained" is not a finding.
   - **License** — the SPDX identifier, not the one the README claims.
   - **Risk** — what breaks the project if it is abandoned, or compromised
     tomorrow: build-only, runtime, or data path.

4. End each row with a verdict: `keep`, `replace`, `remove`, or
   `requires approval` for anything outside the allow-list. The last one stops
   here — approval is the owner's, and one line in the report is the whole
   deliverable for it.

## Done when

- Every direct dependency has a row and a verdict.
- The `check-licenses.sh` quote is in the report.
- A dependency outside the allow-list is named and flagged `requires approval`,
  not quietly kept.
- Nothing was installed, upgraded or removed by the audit itself.
