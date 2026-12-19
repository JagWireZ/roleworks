#!/usr/bin/env bash
# Delegation check (Workstream 9): validate the `Workers:` tables in task report
# files against `delegate.<role>` and `max_workers` in roster.conf.
#
# Checked:
#   - only Builder, Scout, Gauntlet, Inspector and Sentinel may delegate
#     (Captain and Dispatcher may not);
#   - a report with worker rows needs `delegate.<role>=on`;
#   - at most max_workers (default and ceiling 3) rows per role and crew-wide;
#   - each row names a worker id, scope, status and evidence (not blank/none);
#   - Builder writer scopes must not overlap (paths or directories).
#
# Documented only (no command can verify): worker identity/session freshness,
# no reuse across roles, and that workers never write handoffs. Workers are not
# roles and never count toward the Inspector floor.
#
# usage: scripts/check-delegation.sh
#
# Exit status: 0 valid (or no Workers tables); 1 at least one problem; 3 skipped
# (no .crew/tasks scratch or not a git worktree); 2 usage.
set -uo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd -P)" || exit 1
if [ -z "${PROJECT_ROOT:-}" ]; then
  if [ -f "$PWD/roster.conf" ] || [ -d "$PWD/.crew" ] || [ -d "$PWD/roleworks" ]; then
    PROJECT_ROOT="$PWD"
  else
    PROJECT_ROOT="$SCRIPT_DIR/.."
  fi
fi
PROJECT_ROOT="$(cd -- "$PROJECT_ROOT" >/dev/null 2>&1 && pwd -P)" || {
  printf 'error: PROJECT_ROOT is not a directory: %s\n' "$PROJECT_ROOT" >&2
  exit 2
}
cd "$PROJECT_ROOT" || exit 2

usage() {
  printf 'usage: %s\n\n' "$0"
  printf 'Checks Workers tables in .crew/tasks/*/ against delegation config and caps.\n'
}
case "${1:-}" in
  "") ;;
  -h | --help) usage; exit 0 ;;
  *)
    printf 'error: unknown argument: %s\n' "$1" >&2
    usage >&2
    exit 2
    ;;
esac

if [ ! -d "$PROJECT_ROOT/.crew/tasks" ]; then
  printf 'delegation: skipped (no .crew/tasks scratch; delegation evidence is local-only).\n'
  exit 3
fi

max_workers=3
delegate_builder=off
delegate_scout=off
delegate_gauntlet=off
delegate_inspector=off
delegate_sentinel=off
if [ -f "$SCRIPT_DIR/check-crew.sh" ]; then
  for key in max_workers delegate.builder delegate.scout delegate.gauntlet delegate.inspector delegate.sentinel; do
    value="$(PROJECT_ROOT="$PROJECT_ROOT" bash "$SCRIPT_DIR/check-crew.sh" --print "$key" 2>/dev/null || true)"
    [ -n "$value" ] || continue
    case "$key" in
      max_workers) max_workers="$value" ;;
      delegate.builder) delegate_builder="$value" ;;
      delegate.scout) delegate_scout="$value" ;;
      delegate.gauntlet) delegate_gauntlet="$value" ;;
      delegate.inspector) delegate_inspector="$value" ;;
      delegate.sentinel) delegate_sentinel="$value" ;;
    esac
  done
fi
case "$max_workers" in '' | *[!0-9]* | 0) max_workers=3 ;; esac
[ "$max_workers" -gt 3 ] && max_workers=3

delegate_state() {
  case "$1" in
    builder) printf '%s' "$delegate_builder" ;;
    scout) printf '%s' "$delegate_scout" ;;
    gauntlet) printf '%s' "$delegate_gauntlet" ;;
    inspector) printf '%s' "$delegate_inspector" ;;
    sentinel) printf '%s' "$delegate_sentinel" ;;
    *) printf 'off' ;;
  esac
}

trim() {
  local v="$1"
  v="${v#"${v%%[![:space:]]*}"}"
  v="${v%"${v##*[![:space:]]}"}"
  printf '%s' "$v"
}

fail=0
rows_total=0
declare -A role_rows 2>/dev/null || true
builder_scopes=()

record_fail() {
  fail=$((fail + 1))
  printf '  FAIL: %s\n' "$1"
}

check_report() {
  local file="$1" role="$2" task="$3"
  local in_workers=0 header_seen=0 line worker scope status evidence
  while IFS= read -r line || [ -n "$line" ]; do
    if printf '%s' "$line" | grep -qE '^##[[:space:]]+Workers([[:space:]]|$)'; then
      in_workers=1
      header_seen=0
      continue
    fi
    if [ "$in_workers" -eq 1 ]; then
      case "$line" in
        '#'*) in_workers=0; continue ;;
      esac
      case "$line" in
        *'|'*) ;;
        *)
          [ -n "$(trim "$line")" ] && in_workers=0
          continue
          ;;
      esac
      if printf '%s' "$line" | grep -q '^[[:space:]]*|[[:space:]:-]*---'; then
        continue
      fi
      if [ "$header_seen" -eq 0 ] && printf '%s' "$line" | grep -qiE '\|[[:space:]]*worker'; then
        header_seen=1
        continue
      fi
      [ "$header_seen" -eq 1 ] || continue

      IFS='|' read -r -a cells <<<"$line"
      worker="$(trim "${cells[1]:-}")"
      scope="$(trim "${cells[2]:-}")"
      status="$(trim "${cells[3]:-}")"
      evidence="$(trim "${cells[4]:-}")"
      [ -n "$worker" ] || continue
      case "$worker" in '<'*'>'*) continue ;; esac

      rows_total=$((rows_total + 1))
      role_rows["$role"]=$(( ${role_rows["$role"]:-0} + 1 ))

      case "$role" in
        builder | scout | gauntlet | inspector | sentinel) ;;
        *)
          record_fail "$task: $role may not delegate (workers are only allowed for builder, scout, gauntlet, inspector and sentinel)"
          continue
          ;;
      esac
      if [ "$(delegate_state "$role")" != "on" ]; then
        record_fail "$task: $file has worker rows for $role but delegate.$role is off in roster.conf"
      fi
      if [ -z "$worker" ] || [ -z "$scope" ] || [ -z "$status" ] || [ -z "$evidence" ]; then
        record_fail "$task: worker row in $file is missing id, scope, status or evidence"
      fi
      case "$(printf '%s' "$evidence" | tr '[:upper:]' '[:lower:]')" in
        '' | '-' | 'none' | 'n/a' | 'pending')
          record_fail "$task: worker $worker in $file has no evidence"
          ;;
      esac

      if [ "$role" = "builder" ]; then
        local token prev
        for token in $(printf '%s' "$scope" | tr ',' ' '); do
          [ -n "$token" ] || continue
          for prev in "${builder_scopes[@]}"; do
            if [ "$token" = "$prev" ] ||
              [[ "${token%/}" == "${prev%/}"/* ]] ||
              [[ "${prev%/}" == "${token%/}"/* ]]; then
              record_fail "$task: writer scopes overlap for builder workers ($prev and $token)"
            fi
          done
          builder_scopes+=("$token")
        done
      fi
    fi
  done <"$file"
}

for dir in "$PROJECT_ROOT"/.crew/tasks/*/; do
  [ -d "$dir" ] || continue
  task="$(basename -- "$dir")"
  rows_total=0
  role_rows=()
  builder_scopes=()
  for spec in \
    "build-report.md:builder" \
    "handoff.md:builder" \
    "test-report.md:gauntlet" \
    "review.md:inspector" \
    "acceptance-report.md:scout" \
    "sentinel-report.md:sentinel" \
    "report.md:captain"; do
    file="${spec%%:*}"
    role="${spec#*:}"
    [ -f "$dir/$file" ] || continue
    check_report "$dir/$file" "$role" "$task"
  done
done

for role in builder scout gauntlet inspector sentinel captain report; do
  count="${role_rows["$role"]:-0}"
  if [ "$count" -gt "$max_workers" ]; then
    record_fail "role $role declares $count worker(s), over max_workers=$max_workers"
  fi
done
if [ "$rows_total" -gt "$max_workers" ]; then
  record_fail "task declares $rows_total worker(s) crew-wide, over max_workers=$max_workers"
fi

if [ "$fail" -ne 0 ]; then
  printf 'delegation: %d problem(s).\n' "$fail"
  exit 1
fi
if [ "$rows_total" -eq 0 ]; then
  printf 'delegation: no worker rows to validate (delegation is off unless enabled per role).\n'
else
  printf 'delegation: %d worker row(s) valid (max_workers=%d).\n' "$rows_total" "$max_workers"
fi
exit 0
