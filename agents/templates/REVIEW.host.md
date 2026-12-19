# Review policy — <project>

Template for the host-owned `REVIEW.md` used when `review_by_risk=on` in
`roster.conf` (Workstream 8c). Copy it to the host root; `hire.sh` never
overwrites a host file automatically.

## What failure means

A change fails review when it violates a rule in
`<crew_dir>/docs/guardrails.md`, misses the brief's acceptance criteria, hides a
failed or skipped check, or touches a path outside the declared scope without
the human owner's approval.

## Findings

- Every finding names **file:line** evidence and what breaks:
  `path/to/file.ext:42 — reason`.
- Findings are ordered by severity. Nits are capped at **five**; a review with
  more than five nits fails `scripts/check-handoff.sh`.
- A finding without file:line evidence is invalid and blocks `Verdict: PASS`.

## Risk-scaled review

`review_by_risk=on` keeps the Inspector floor for every Builder-authored change:
the Inspector is never the author and still writes `review.md` with `Verdict:`.
Docs-only changes get a lighter pass but still need the Inspector.

When `high_risk_paths=` is set and a change touches one of those paths, a second
fresh reviewer is required in addition to the Inspector: use a Delegation
reviewer when `delegate.inspector=on`, otherwise a fresh-session handoff under
`.crew/tasks/<task>/handoffs/`. Each reviewer files its evidence; the Inspector
merges the findings into one verdict and applies the nit cap.

## Ownership

Changes to `scripts/`, `scripts/verify.d/`, CI config, `roster.conf`, `AGENTS.md`
and `tests/acceptance/` need the human owner listed in CODEOWNERS
(`agents/templates/CODEOWNERS.host`). Acceptance tests are written first and
reviewed by a human; the harness deny recipe in
`<crew_dir>/docs/harness-interop.md` can block agent edits to that folder.
