# 0017. Scanner strictness transition

- Status: accepted
- Date: 2026-12-19

## Context

`verify.sh` treats a skipped check as a skip, and `REQUIRE_SCANNERS=1` was the
only way to turn a skipped `secrets` or `licenses` scan into a failure. A green
local or pipeline run could therefore hide a missing scanner. Making strict mode
the default immediately would break existing hosts on a minor upgrade, so the
change needs a warning release and an explicit opt-out.

## Decision

Use a two-release transition:

- **This next minor (warning release).** Add `scripts/install-scanners.sh` to
  install the pinned scanners (gitleaks with a release checksum check) at the
  host's request, never from `hire.sh`. Each scanner reports `passed`, `failed`
  or `skipped (tool missing)`, a final `scanners:` line counts them, and a
  skipped scanner still exits 0 but prints a loud `SCANNER WARNING` telling the
  host what becomes strict and how to opt in early. `REQUIRE_SCANNERS=1` still
  fails immediately so CI can opt in now; the committed CI adapters set it.
  Add the history secret scan (`secrets-history`) as its own scanner check.
- **The following minor (strict default).** Skipped scanner checks fail by
  default unless `ALLOW_SKIPPED_SCANNERS=1` is set; the opt-out prints the loud
  `NOT PROVEN:` banner naming every skipped scan. `REQUIRE_SCANNERS=1` stays as
  an explicit strict switch.

Strict applies to scanner checks only: `secrets`, `licenses` and
`secrets-history`. `REQUIRE_TOOLING` stays separate: it is about whether the
host's own stack ran, not whether a scanner was present.

## Consequences

- Existing hosts keep passing the warning release unless they opt in with
  `REQUIRE_SCANNERS=1` or install the scanners; the following minor is announced
  as breaking in the changelog with a migration note naming
  `ALLOW_SKIPPED_SCANNERS=1`.
- History scanning runs on every pull request with the CI adapters and can be
  run nightly on large repositories with `verify.sh --only secrets-history`; it
  needs full history (`fetch-depth: 0` in the GitHub template,
  `GIT_DEPTH: '0'` in the GitLab template).
- `hire.sh` still installs no tools and touches no scanner path; installing the
  scanners remains an explicit host action.
