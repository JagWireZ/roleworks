# 0016. Host-owned CI adapter templates

- Status: accepted
- Date: 2026-12-19

## Context

The crew ships no pipeline of its own: `CREW.md` and `docs/ci-contract.md` keep
this repository free of provider CI files, because a pipeline is an adapter for
the host's forge. Hosts still need a correct starting point that checks out
submodules and full history, installs the scanners and enforces the gate, and
the review found that "no pipeline runs `verify.sh`" was a gap in adoption.

## Decision

Ship reference CI adapters under `agents/templates/ci/` — GitHub Actions
(`verify.github.yml`), GitLab CI (`verify.gitlab-ci.yml`) and a generic shell
runner (`verify.generic.sh`). They are host-owned adapters copied into the host
(`.github/workflows/verify.yml`, `.gitlab-ci.yml` or the runner's config), never
executed from the crew folder, and this repository commits no `.github/`,
`.gitlab-ci.yml` or other provider CI file. `scripts/hire.sh --with-ci
github|gitlab` copies the selected adapter only when asked: no flag writes
nothing CI-related and prints the manual step; an existing identical file is kept
with exit `0`; a different existing file is refused before any write. The branch
policy that makes the check a real gate is a host checklist in
`docs/branch-protection.md`.

## Consequences

- The crew repository stays pipeline-free while hosts get a tested, pinned
  starting template (actions pinned to a commit SHA, gitleaks pinned with a
  release checksum check).
- The installer gains one opt-in write, so a dry run lists the exact CI path and
  the default five-file write set is unchanged.
- The example repository is where the templates are actually run as a gate
  (workstream 6 of the improvement plan); changing that for this repository needs
  a separate, explicit charter decision.
