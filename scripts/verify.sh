#!/usr/bin/env bash
# Single entry point for "is this repository healthy?".
# Discovers configured tooling and runs what exists. Exit status is the gate.
#
# usage: scripts/verify.sh [--list] [--only <check>]
#
#   --list         print the checks this repository would run, then exit
#   --only NAME    run one check by name (for skills; stack-specific commands
#                  live in agents/skills/stacks/)
#
# Optional checks report exit 3 when they could not run; that is counted as
# "skipped", never as a pass, and the verdict names every skip under
# `NOT PROVEN:` so a green run cannot hide what it did not check.
#
# Environment switches: REQUIRE_TOOLING=1 (a run with no project check fails),
# REQUIRE_SCANNERS=1 (a skipped secrets, licenses or secrets-history scan
# fails; the default is a loud warning in this release and becomes strict in the
# next minor release), SCOPE_PATHS (the opt-in diff-scope list), HISTORY_BASE
# (optional revision for the history secret scan), HISTORY_BASE and PR_TITLE /
# PR_BODY_FILE (squash-merge trailer fallback). The table and the contract:
# docs/ci-contract.md.
#
# Extension point: the host's own checks live in scripts/verify.d/*.sh and run
# in name order (LC_ALL=C), each as its own check labelled `verify.d/<name>`
# with the same exit contract (0 ok, 3 skipped, anything else failed).
#
# Roots: PROJECT_ROOT (the environment variable wins, otherwise the parent of
# this script's folder) is the project the checks run against. Sibling checks
# and shipped assets are found via SCRIPT_DIR, never via the current directory,
# so a host wrapper can point this script at the host root.
#
# Modes: CREW_MODE=crew|host. The host wrapper exports `host`; left unset, the
# mode follows PROJECT_ROOT — the crew root is crew mode, any other root is host
# mode. Crew mode checks the crew repository itself, including `selftest.sh`;
# host mode checks the host and never wires the crew's own selftest in.
set -uo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd -P)" || exit 1
requested_root="${PROJECT_ROOT:-$SCRIPT_DIR/..}"
PROJECT_ROOT="$(cd -- "$requested_root" >/dev/null 2>&1 && pwd -P)" || {
  printf 'error: PROJECT_ROOT is not a directory: %s\n' "$requested_root" >&2
  exit 1
}
cd "$PROJECT_ROOT" || exit 1
# Exported so a project check, a scanner and a scripts/verify.d/ script all see
# the same root this run resolved.
export PROJECT_ROOT

CREW_ROOT="$(cd -- "$SCRIPT_DIR/.." >/dev/null 2>&1 && pwd -P)" || exit 1
if [ -n "${CREW_MODE:-}" ]; then
  crew_mode="$CREW_MODE"
elif [ "$PROJECT_ROOT" = "$CREW_ROOT" ]; then
  crew_mode=crew
else
  crew_mode=host
fi
case "$crew_mode" in
  crew | host) ;;
  *)
    printf 'error: CREW_MODE must be crew or host, got %s\n' "$crew_mode" >&2
    exit 2
    ;;
esac
CREW_MODE="$crew_mode"
export CREW_MODE

# The guidance a failure points at must exist where the run happens: at a host
# root there is no CREW.md, only the host's AGENTS.md and the wrapper. Both
# strict-mode branches and the empty-repository branch use this, so they cannot
# drift apart.
contract_hint() {
  if [ "$CREW_MODE" = "host" ]; then
    printf 'AGENTS.md and the host wrapper scripts/verify.sh'
  else
    printf 'CREW.md'
  fi
}

only=""
list=0
ran=0
failed=0
skipped=0
skipped_names=""
scanner_passed=0
scanner_failed=0
scanner_skipped=0
scanner_skipped_names=""
tooling=0
tooling_tests=0
is_project=0

usage() {
  printf 'usage: %s [--list] [--only <check>]\n\n' "$0"
  printf 'Runs the checks this repository has, and treats a skip as a skip.\n'
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    --only)
      [ "$#" -ge 2 ] || { printf 'error: --only needs a check name\n' >&2; exit 2; }
      only="$2"
      shift 2
      ;;
    --only=*)
      only="${1#--only=}"
      shift
      ;;
    --list)
      list=1
      shift
      ;;
    -h | --help)
      usage
      exit 0
      ;;
    *)
      printf 'error: unknown argument: %s\n' "$1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

matches_only() {
  local label="$1"
  [ -z "$only" ] && return 0
  [ "$label" = "$only" ] && return 0
  # `test` is the portable alias for whichever test runner the stack uses.
  if [ "$only" = "test" ]; then
    case "$label" in
      test | pytest | "go test" | "cargo test" | "make check") return 0 ;;
    esac
  fi
  return 1
}

is_scanner_label() {
  case "$1" in
    secrets | licenses | secrets-history) return 0 ;;
  esac
  return 1
}

run_check() {
  local label="$1" rc scanner=0
  shift

  if ! matches_only "$label"; then return 0; fi
  if [ "$list" -eq 1 ]; then printf '%s\n' "$label"; return 0; fi
  if is_scanner_label "$label"; then scanner=1; fi

  printf '\n==> %s\n' "$label"
  "$@"
  rc=$?
  case "$rc" in
    0)
      if [ "$scanner" -eq 1 ]; then
        printf '    passed\n'
        scanner_passed=$((scanner_passed + 1))
      else
        printf '    ok\n'
      fi
      ran=$((ran + 1))
      ;;
    3)
      # A scanner that could not run is the gap a green pipeline hides. The
      # switch turns that skip into a failure without touching the others; the
      # default in this release is a loud warning so hosts can prepare for the
      # strict default in the next minor release.
      if [ "$scanner" -eq 1 ] && [ "${REQUIRE_SCANNERS:-0}" = "1" ]; then
        printf '    failed (REQUIRE_SCANNERS=1: the %s scanner could not run)\n' "$label"
        ran=$((ran + 1))
        failed=$((failed + 1))
        scanner_failed=$((scanner_failed + 1))
        return 0
      fi
      if [ "$scanner" -eq 1 ]; then
        printf '    skipped (tool missing)\n'
        scanner_skipped=$((scanner_skipped + 1))
        scanner_skipped_names="${scanner_skipped_names:+$scanner_skipped_names, }$label"
      else
        printf '    skipped\n'
      fi
      skipped=$((skipped + 1))
      skipped_names="${skipped_names:+$skipped_names, }$label"
      ;;
    *)
      if [ "$scanner" -eq 1 ]; then
        printf '    failed\n'
        scanner_failed=$((scanner_failed + 1))
      else
        printf '    FAILED\n'
      fi
      ran=$((ran + 1))
      failed=$((failed + 1))
      ;;
  esac

  # Only an executed project check satisfies REQUIRE_TOOLING. An opt-in check,
  # a scanner, or a skip does not prove the project itself was verified.
  if [ "$is_project" -eq 1 ] && [ "$rc" -ne 3 ]; then
    tooling=$((tooling + 1))
    case "$label" in
      test | pytest | "go test" | "cargo test" | "make check") tooling_tests=$((tooling_tests + 1)) ;;
    esac
  fi
  return 0
}

run_project() {
  is_project=1
  run_check "$@"
  is_project=0
}

has_npm_script() {
  [ -f package.json ] || return 1
  node -e "process.exit(require('./package.json').scripts?.['$1'] ? 0 : 1)" 2>/dev/null
}

# Node / TypeScript
if has_npm_script lint; then run_project "lint" npm run --silent lint; fi
if has_npm_script typecheck; then run_project "typecheck" npm run --silent typecheck; fi
if has_npm_script test; then run_project "test" npm run --silent test; fi

# Python
if [ -f pyproject.toml ] || [ -f setup.cfg ]; then
  if command -v ruff >/dev/null 2>&1; then run_project "ruff" ruff check .; fi
  if command -v mypy >/dev/null 2>&1; then run_project "mypy" mypy .; fi
  if command -v pytest >/dev/null 2>&1; then run_project "pytest" pytest -q; fi
fi

# Go
if [ -f go.mod ]; then
  run_project "go vet" go vet ./...
  run_project "go test" go test ./...
fi

# Rust
if [ -f Cargo.toml ]; then
  run_project "cargo test" cargo test --quiet
fi

# Makefile as a fallback contract
if [ -f Makefile ] && grep -qE '^check:' Makefile; then
  run_project "make check" make check
fi

# Project extension point: the host's own checks, in name order, after the
# discovered tooling and the scanners, before the crew's own checks. Each file
# is its own check and keeps the 0/3/failure contract; a script that needs a
# tool exits 3 when it is absent, never 0.
if [ -d "$PROJECT_ROOT/scripts/verify.d" ]; then
  while IFS= read -r script; do
    [ -f "$script" ] || continue
    run_check "verify.d/$(basename -- "$script" .sh)" bash "$script"
  done < <(printf '%s\n' "$PROJECT_ROOT"/scripts/verify.d/*.sh | LC_ALL=C sort)
fi

# Secret scanning (docs/decisions/0002): preinstalled gitleaks only. A build
# never fetches a third-party binary, and an absent binary is "skipped", never
# "pass". The scan covers the working tree; history scanning is a separate,
# slower release/CI step recorded in the decision.
check_secrets() {
  if ! command -v gitleaks >/dev/null 2>&1; then
    printf 'gitleaks is not installed; install it locally to enable this scan.\n'
    return 3
  fi
  # v8.19+ deprecates `detect` in favor of `dir` / `git`. Prefer the current
  # form, and fall back for older preinstalled binaries.
  if gitleaks dir --help >/dev/null 2>&1; then
    gitleaks dir --redact .
  else
    gitleaks detect --no-git --source . --redact
  fi
}
run_check "secrets" check_secrets

# History secret scan: separate from the working-tree scan so a large repo can
# run it on every pull request or nightly (`verify.sh --only secrets-history`).
# Missing gitleaks or a non-git root exits 3, never 0.
if [ -f "$SCRIPT_DIR/check-secrets-history.sh" ]; then
  run_check "secrets-history" bash "$SCRIPT_DIR/check-secrets-history.sh"
fi

# Dependency licenses (docs/decisions/0003). Exit 3 from the checker means
# nothing could be inspected, which is a skip.
run_check "licenses" bash "$SCRIPT_DIR/check-licenses.sh"

# Crew config: validates the host's roster.conf and skills.conf against the
# crew folder and the overlay (docs/crew-config.md). No roster.conf is exit 3,
# reported skipped, so a host with no roster never reads as "validated".
# PROJECT_ROOT, exported above by the wrapper or derived here, decides which
# config is checked.
if [ -f "$SCRIPT_DIR/check-crew.sh" ]; then
  run_check "crew" bash "$SCRIPT_DIR/check-crew.sh"
fi

# Task attribution (host mode): a working tree that differs from HEAD must name
# an open task brief, or the prompt was handled outside the team (AGENTS.md
# § The routing gate). Crew mode skips it: this repository's own changes are not
# host tasks, and its contract is CREW.md.
if [ "$CREW_MODE" = "host" ] && [ -f "$SCRIPT_DIR/check-task.sh" ]; then
  run_check "task" bash "$SCRIPT_DIR/check-task.sh"
fi

# History attribution (host mode): commits in BASE..HEAD touching product_paths
# need a Crew-Task: trailer. Missing product_paths or require_task_trailer=off
# exits 3 (skipped, NOT PROVEN); the warn mode reports but passes.
if [ "$CREW_MODE" = "host" ] && [ -f "$SCRIPT_DIR/check-history.sh" ]; then
  run_check "history" bash "$SCRIPT_DIR/check-history.sh"
fi

# Ownership (host mode, opt-in): only when the host has a CODEOWNERS file.
# Hosts without CODEOWNERS are not failed by default.
if [ "$CREW_MODE" = "host" ] && [ -f "$SCRIPT_DIR/check-ownership.sh" ]; then
  if [ -f "$PROJECT_ROOT/.github/CODEOWNERS" ] || [ -f "$PROJECT_ROOT/CODEOWNERS" ] || [ -f "$PROJECT_ROOT/docs/CODEOWNERS" ]; then
    run_check "ownership" bash "$SCRIPT_DIR/check-ownership.sh"
  fi
fi

# Task size (host mode): a brief marked Size: small must stay within
# small_diff_limit= lines. No small brief is a pass; no scratch is skipped.
if [ "$CREW_MODE" = "host" ] && [ -f "$SCRIPT_DIR/check-size.sh" ]; then
  run_check "size" bash "$SCRIPT_DIR/check-size.sh"
fi

# Delegation (host mode): Workers tables in task reports must match the
# delegate.<role> switches, caps, disjoint writer scopes and evidence rule.
if [ "$CREW_MODE" = "host" ] && [ -f "$SCRIPT_DIR/check-delegation.sh" ]; then
  run_check "delegation" bash "$SCRIPT_DIR/check-delegation.sh"
fi

# Closeout (host mode): a task with activity beyond the brief needs the Captain's
# closing row and report.md, no pending handoffs, and a matching export when
# docs/reports/ exists. No task scratch at all is a skip (exit 3), never a pass.
if [ "$CREW_MODE" = "host" ] && [ -f "$SCRIPT_DIR/check-closeout.sh" ]; then
  run_check "closeout" bash "$SCRIPT_DIR/check-closeout.sh"
fi

# Documentation invariants: links, ADR index, catalogs, layout, stale refs.
# CREW_MODE (exported above) tells the checker whether to scan this crew or the
# host that keeps it in a subfolder.
if [ -f "$SCRIPT_DIR/check-docs.sh" ]; then
  run_check "docs" bash "$SCRIPT_DIR/check-docs.sh"
fi

# Regression tests for the checks themselves. Crew mode only: a host run must
# never execute the crew's own selftest. Not a project check either way, so
# strict mode still means "the host's stack was verified".
if [ "$CREW_MODE" = "crew" ] && [ -f "$SCRIPT_DIR/selftest.sh" ]; then
  run_check "selftest" bash "$SCRIPT_DIR/selftest.sh"
fi

# Diff scope: SCOPE_PATHS is the per-run override; product_paths= in
# roster.conf is the configured fallback, read through the one parser. If
# neither is set, host mode prints a loud SCOPE WARNING; never guess a default.
scope_paths_value="${SCOPE_PATHS:-}"
scope_from="SCOPE_PATHS"
if [ -z "$scope_paths_value" ] && [ -f "$SCRIPT_DIR/check-crew.sh" ]; then
  if value="$(PROJECT_ROOT="$PROJECT_ROOT" bash "$SCRIPT_DIR/check-crew.sh" --print product_paths 2>/dev/null)"; then
    if [ -n "$value" ]; then
      scope_paths_value="$value"
      scope_from="product_paths in roster.conf"
    fi
  fi
fi
scope_warn_needed=0
if [ -n "$scope_paths_value" ]; then
  read -r -a scope_paths <<<"$scope_paths_value"
  printf '\nscope paths from %s\n' "$scope_from"
  run_check "scope" bash "$SCRIPT_DIR/check-scope.sh" "${scope_paths[@]}"
elif [ "$CREW_MODE" = "host" ] && [ "$list" -eq 0 ] && [ -z "$only" ]; then
  scope_warn_needed=1
fi

if [ "$list" -eq 1 ]; then
  exit 0
fi

# Selecting a check that does not exist must not look like a pass.
if [ -n "$only" ] && [ "$ran" -eq 0 ] && [ "$failed" -eq 0 ] && [ "$skipped" -eq 0 ]; then
  printf '\nNo check matched --only %s. Run ./scripts/verify.sh --list.\n' "$only" >&2
  exit 2
fi

# A green run with skips proves less than it looks like. Name the gaps in the
# verdict before the summary, and keep the exit status honest.
not_proven() {
  [ -n "$skipped_names" ] || return 0
  printf '\nNOT PROVEN: %s\n' "$skipped_names"
}

# Warning-release behaviour (docs/decisions/0017): a skipped scanner still lets
# this release pass, but the verdict says loudly what the next minor will make
# strict and how to opt in early.
scanner_warning() {
  [ -n "$scanner_skipped_names" ] || return 0
  printf '\nSCANNER WARNING: skipped in this release: %s.\n' "$scanner_skipped_names"
  printf 'Scanner skips will fail by default in the next minor release. Run\n'
  printf 'scripts/install-scanners.sh to install them, or set REQUIRE_SCANNERS=1 to\n'
  printf 'fail now (ALLOW_SKIPPED_SCANNERS=1 will be the explicit opt-out then).\n'
}

scanner_summary() {
  if [ $((scanner_passed + scanner_failed + scanner_skipped)) -eq 0 ]; then return 0; fi
  printf 'scanners: %d passed, %d skipped (tool missing), %d failed.\n' \
    "$scanner_passed" "$scanner_skipped" "$scanner_failed"
}

if [ "${REQUIRE_TOOLING:-0}" = "1" ]; then
  if [ "$tooling" -eq 0 ]; then
    printf '\nREQUIRE_TOOLING=1 but no project check ran.\n'
    printf 'Configure lint/typecheck/test and wire them into this script (see\n'
    printf '%s), or leave REQUIRE_TOOLING unset to allow an empty repository.\n' "$(contract_hint)"
    exit 1
  fi
  if [ "$tooling_tests" -eq 0 ]; then
    printf '\nREQUIRE_TOOLING=1 but no test check ran: lint and typecheck alone do not\n'
    printf 'prove the project works. Add a test command that this script discovers\n'
    printf '(see %s).\n' "$(contract_hint)"
    exit 1
  fi
fi

if [ "$tooling" -eq 0 ] && [ "$ran" -eq 0 ]; then
  printf '\nNo project check ran. Add lint/typecheck/test commands and wire them\n'
  printf 'into this script (see %s). Treating as a pass for a fresh repo.\n' "$(contract_hint)"
  if [ "$skipped" -ne 0 ]; then
    printf 'skipped: %d (not a pass)\n' "$skipped"
  fi
  not_proven
  scanner_warning
  if [ "$scope_warn_needed" -eq 1 ]; then
    printf '\nSCOPE WARNING: no SCOPE_PATHS or product_paths= set; diff scope is not checked.\n'
  fi
  scanner_summary
  exit 0
fi

if [ "$failed" -ne 0 ]; then
  not_proven
  scanner_warning
  if [ "$scope_warn_needed" -eq 1 ]; then
    printf '\nSCOPE WARNING: no SCOPE_PATHS or product_paths= set; diff scope is not checked.\n'
  fi
  scanner_summary
  printf '\npassed %d, skipped %d, failed %d.\n' "$((ran - failed))" "$skipped" "$failed"
  exit 1
fi

not_proven
scanner_warning
if [ "$scope_warn_needed" -eq 1 ]; then
  printf '\nSCOPE WARNING: no SCOPE_PATHS or product_paths= set; diff scope is not checked.\n'
fi
scanner_summary

if [ "$skipped" -ne 0 ]; then
  printf '\npassed %d, skipped %d, failed 0.\n' "$ran" "$skipped"
  exit 0
fi

printf '\nAll %d check(s) passed.\n' "$ran"
