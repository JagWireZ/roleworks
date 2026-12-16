#!/usr/bin/env bash
# Export a task's closeout report to the host-owned durable path.
#
# usage: scripts/export-report.sh <task>
#
# Copies .crew/tasks/<task>/report.md to docs/reports/<task>.md at PROJECT_ROOT.
# The working copy stays in .crew/ scratch; docs/reports/ is host-owned and can
# be committed. When docs/reports/ exists, scripts/check-closeout.sh requires the
# export to exist and match the working copy.
#
# Exit status: 0 exported; 1 missing report or write failure; 2 usage.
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

usage() {
  printf 'usage: %s <task>\n\n' "$0"
  printf 'Copies .crew/tasks/<task>/report.md to docs/reports/<task>.md.\n'
}

if [ "$#" -ne 1 ]; then
  usage >&2
  exit 2
fi
task="$1"
case "$task" in
  '' | *[!A-Za-z0-9._-]* | . | ..)
    printf 'error: invalid task name: %s\n' "$task" >&2
    exit 2
    ;;
esac

src="$PROJECT_ROOT/.crew/tasks/$task/report.md"
if [ ! -f "$src" ]; then
  printf 'error: no closeout report at .crew/tasks/%s/report.md\n' "$task" >&2
  exit 1
fi

dst_dir="$PROJECT_ROOT/docs/reports"
mkdir -p "$dst_dir" || {
  printf 'error: could not create docs/reports/\n' >&2
  exit 1
}
dst="$dst_dir/$task.md"
cp "$src" "$dst" || {
  printf 'error: could not write %s\n' "$dst" >&2
  exit 1
}
printf 'exported: .crew/tasks/%s/report.md -> docs/reports/%s.md\n' "$task" "$task"
