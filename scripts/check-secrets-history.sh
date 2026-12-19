#!/usr/bin/env bash
# History secret scan: look for secrets in git history with gitleaks. This is
# separate from the working-tree scan in verify.sh so a large repository can run
# it on every pull request or nightly (`verify.sh --only secrets-history`).
#
# Exit codes: 0 = no finding; 1 = a finding (or scanner failure); 3 = skipped
# because gitleaks is absent or PROJECT_ROOT is not a git worktree. A skip is
# never a pass.
#
# Environment: PROJECT_ROOT (the environment variable wins, otherwise the parent
# of this script's folder) and HISTORY_BASE (an optional revision; when set the
# scan covers HISTORY_BASE..HEAD, otherwise full history). History scanning over
# a full clone is why the CI adapters check out with fetch-depth 0.
set -uo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd -P)" || exit 1
requested_root="${PROJECT_ROOT:-$SCRIPT_DIR/..}"
PROJECT_ROOT="$(cd -- "$requested_root" >/dev/null 2>&1 && pwd -P)" || {
  printf 'error: PROJECT_ROOT is not a directory: %s\n' "$requested_root" >&2
  exit 1
}
cd "$PROJECT_ROOT" || exit 1

if ! command -v gitleaks >/dev/null 2>&1; then
  printf 'gitleaks is not installed; install it with scripts/install-scanners.sh to enable the history scan.\n'
  exit 3
fi

if ! git -C "$PROJECT_ROOT" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  printf 'not a git worktree; history secret scan skipped.\n'
  exit 3
fi

base="${HISTORY_BASE:-}"
# v8.19+ deprecates `detect` in favor of `dir` / `git`. Prefer the current
# form, and fall back for older preinstalled binaries.
if gitleaks git --help >/dev/null 2>&1; then
  if [ -n "$base" ]; then
    gitleaks git --redact --log-opts="${base}..HEAD" .
  else
    gitleaks git --redact .
  fi
else
  if [ -n "$base" ]; then
    gitleaks detect --source . --redact --log-opts="${base}..HEAD"
  else
    gitleaks detect --source . --redact
  fi
fi
