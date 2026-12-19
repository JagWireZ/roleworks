#!/usr/bin/env bash
# Task-size rule: a brief marked `Size: small` must stay within
# `small_diff_limit=` lines (default 200) of changes from its Baseline commit.
# `Size: standard` or an unset size is not limited here.
#
# Counts added and deleted lines from the working tree against the brief's
# Baseline (or HEAD when no baseline is written), plus untracked files; crew
# infrastructure (`.crew/`, crew_dir and overlay_dir) is excluded.
#
# usage: scripts/check-size.sh [task]
#
# Exit status: 0 all small tasks fit, or no small brief exists; 1 a small task
# exceeds the limit; 3 skipped (no .crew/tasks scratch, not a git worktree, or
# no brief); 2 usage.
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
  printf 'usage: %s [task]\n\n' "$0"
  printf 'Fails a brief marked Size: small over small_diff_limit= lines.\n'
}
task_arg=""
case "$#" in
  0) ;;
  1)
    case "$1" in
      -h | --help) usage; exit 0 ;;
      *) task_arg="$1" ;;
    esac
    ;;
  *)
    usage >&2
    exit 2
    ;;
esac

if ! git -C "$PROJECT_ROOT" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  printf 'size: skipped (not a git worktree; the diff limit cannot be measured).\n'
  exit 3
fi

crew_dir=roleworks
overlay_dir=crew-local
limit=200
if [ -f "$SCRIPT_DIR/check-crew.sh" ]; then
  if value="$(PROJECT_ROOT="$PROJECT_ROOT" bash "$SCRIPT_DIR/check-crew.sh" --print crew_dir 2>/dev/null)"; then
    [ -n "$value" ] && crew_dir="$value"
  fi
  if value="$(PROJECT_ROOT="$PROJECT_ROOT" bash "$SCRIPT_DIR/check-crew.sh" --print overlay_dir 2>/dev/null)"; then
    [ -n "$value" ] && overlay_dir="$value"
  fi
  if value="$(PROJECT_ROOT="$PROJECT_ROOT" bash "$SCRIPT_DIR/check-crew.sh" --print small_diff_limit 2>/dev/null)"; then
    [ -n "$value" ] && limit="$value"
  fi
fi
case "$limit" in '' | *[!0-9]* | 0) limit=200 ;; esac

if [ ! -d "$PROJECT_ROOT/.crew/tasks" ]; then
  printf 'size: skipped (no .crew/tasks scratch; small-task limits are local-only).\n'
  exit 3
fi

is_excluded() {
  local file="$1"
  case "$file" in
    .crew | .crew/* | "$crew_dir" | "$crew_dir"/* | "$overlay_dir" | "$overlay_dir"/*) return 0 ;;
  esac
  return 1
}

fail=0
checked=0
for dir in "$PROJECT_ROOT"/.crew/tasks/*/; do
  [ -d "$dir" ] || continue
  task="$(basename -- "$dir")"
  if [ -n "$task_arg" ] && [ "$task" != "$task_arg" ]; then continue; fi
  brief="$dir/brief.md"
  [ -f "$brief" ] || continue
  size="$(sed -nE 's/^[[:space:]]*[-*]*[[:space:]]*Size:[[:space:]]*`?([A-Za-z]+)`?.*/\1/p' "$brief" | sed -n '1p' | tr '[:upper:]' '[:lower:]')"
  [ "$size" = "small" ] || continue
  checked=$((checked + 1))
  baseline="$(sed -n 's/^[[:space:]]*[-*]*[[:space:]]*Baseline:[[:space:]]*commit[[:space:]]*`\([^`]*\)`.*/\1/p' "$brief" | sed -n '1p')"
  base="${baseline:-HEAD}"
  if ! git -C "$PROJECT_ROOT" rev-parse --verify --quiet "${base}^{commit}" >/dev/null; then
    printf '  FAIL: %s: Size: small brief baseline %s does not resolve to a commit\n' "$task" "$base"
    fail=$((fail + 1))
    continue
  fi

  total=0
  while IFS=$'\t' read -r added deleted path; do
    [ -n "${path:-}" ] || continue
    is_excluded "$path" && continue
    [[ "$added" =~ ^[0-9]+$ ]] && total=$((total + added))
    [[ "$deleted" =~ ^[0-9]+$ ]] && total=$((total + deleted))
  done < <(git -C "$PROJECT_ROOT" -c core.quotepath=false diff --numstat "$base" -- 2>/dev/null)

  while IFS= read -r -d '' path; do
    [ -n "$path" ] || continue
    is_excluded "$path" && continue
    lines="$(wc -l <"$PROJECT_ROOT/$path" 2>/dev/null | tr -d ' ')"
    [ -n "$lines" ] && total=$((total + lines))
  done < <(git -C "$PROJECT_ROOT" -c core.quotepath=false ls-files --others --exclude-standard -z 2>/dev/null)

  if [ "$total" -gt "$limit" ]; then
    printf '  FAIL: %s: Size: small task changed %d line(s), over small_diff_limit=%d; use Size: standard or split the task\n' \
      "$task" "$total" "$limit"
    fail=$((fail + 1))
  fi
done

if [ "$fail" -ne 0 ]; then
  printf 'size: %d small task(s) exceed the diff limit.\n' "$fail"
  exit 1
fi
if [ "$checked" -eq 0 ]; then
  printf 'size: no small task brief to check (standard tasks are unlimited here).\n'
  exit 0
fi
printf 'size: %d small task(s) within small_diff_limit=%d.\n' "$checked" "$limit"
exit 0
