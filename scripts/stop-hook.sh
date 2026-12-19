#!/usr/bin/env bash
# Example harness stop hook (Workstream 8b). Runs verify.sh and turns a failing
# result into exit code 2 with the failure output on stderr, which Claude Code
# feeds back to the agent on Stop (docs/harness-interop.md records the source).
#
# It keeps the existing three-attempt cap: the first two failures return exit 2
# with feedback; the third failure prints an escalation message and returns 0 so
# the agent stops and reports instead of looping. A passing run clears the
# counter and exits 0. verify.sh's own exit codes are unchanged; this wrapper is
# the only place exit 2 means "feedback".
#
# The state file lives in git-ignored `.crew/stop-hook.attempts` (override with
# STOP_HOOK_STATE). The hook is opt-in for a host harness; the crew never writes
# a harness settings file.
set -uo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd -P)" || exit 1
requested_root="${PROJECT_ROOT:-$SCRIPT_DIR/..}"
PROJECT_ROOT="$(cd -- "$requested_root" >/dev/null 2>&1 && pwd -P)" || {
  printf 'error: PROJECT_ROOT is not a directory: %s\n' "$requested_root" >&2
  exit 1
}
export PROJECT_ROOT

verify="${VERIFY_SH:-$SCRIPT_DIR/verify.sh}"
state="${STOP_HOOK_STATE:-$PROJECT_ROOT/.crew/stop-hook.attempts}"
mkdir -p "$(dirname -- "$state")" 2>/dev/null || true

out="$(bash "$verify" 2>&1)"
rc=$?
if [ "$rc" -eq 0 ]; then
  rm -f "$state"
  exit 0
fi

attempts=0
if [ -f "$state" ]; then
  attempts="$(tr -cd '0-9' <"$state" 2>/dev/null || true)"
  [ -n "$attempts" ] || attempts=0
fi
attempts=$((attempts + 1))
printf '%s\n' "$attempts" >"$state" 2>/dev/null || true

if [ "$attempts" -lt 3 ]; then
  printf '%s\n' "$out" >&2
  printf '\nstop-hook: verify.sh failed (attempt %d/3, exit=%d). Fix the failure and try again.\n' \
    "$attempts" "$rc" >&2
  exit 2
fi

printf '%s\n' "$out" >&2
printf '\nstop-hook: verify.sh still fails after 3 attempts (exit=%d). Stop and report the failure and what remains; do not start a fourth run.\n' \
  "$rc" >&2
rm -f "$state"
exit 0
