#!/usr/bin/env bash
# Task attribution: a changed working tree must name the task it belongs to.
#
# A host that hired the crew routes every prompt through the Captain, and the
# Captain opens `.crew/tasks/<task>/brief.md` before an implementer edits a
# tracked file (AGENTS.md § The routing gate). This check makes the first half
# observable: it compares the working tree with HEAD and fails when tracked
# product files differ and no brief is open.
#
# What it cannot prove: that a prompt was routed at all. A prompt that changes
# nothing leaves no trace, and a brief can be written after the edit. The check
# stops the common failure — a session editing around the team and calling the
# result done — not a determined one.
#
# Outside the gate: the crew folder, the overlay, `.crew/` scratch, and the
# files the installer writes (`AGENTS.md`, `roster.conf`, `skills.conf`,
# `scripts/verify.sh`, `.gitignore`, `.gitmodules`). Hiring and configuring the crew happens before
# the first task and must not require a brief.
#
# A brief counts as open until its folder's `assembly.md` carries a Captain row
# with a decision (ACCEPTED, CHANGES REQUESTED or BLOCKED).
#
# Working tree only: committed history is not re-judged, and a clean checkout
# (a pipeline) passes because there is nothing to attribute.
#
# usage: scripts/check-task.sh
#
# Exit status: 0 attributed, or nothing changed; 1 changed with no open brief;
# 3 skipped (not a git worktree, or no baseline commit yet).
set -uo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd -P)" || exit 1
PROJECT_ROOT="${PROJECT_ROOT:-$SCRIPT_DIR/..}"
PROJECT_ROOT="$(cd -- "$PROJECT_ROOT" >/dev/null 2>&1 && pwd -P)" || {
  printf 'error: PROJECT_ROOT is not a directory: %s\n' "$PROJECT_ROOT" >&2
  exit 2
}
cd "$PROJECT_ROOT" || exit 2

if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  printf 'not a git worktree; there is no baseline to attribute changes to.\n'
  exit 3
fi

if ! git rev-parse --verify -q HEAD >/dev/null 2>&1; then
  printf 'no baseline commit yet; the first commit has no task to attribute to.\n'
  exit 3
fi

# crew_dir and overlay_dir come from the one parser (check-crew.sh). Without a
# roster, use the installer's defaults: a host with no config has no team, and
# this is not the check that should report that.
crew_dir=roleworks
overlay_dir=crew-local
if [ -f "$SCRIPT_DIR/check-crew.sh" ]; then
  if value="$(PROJECT_ROOT="$PROJECT_ROOT" bash "$SCRIPT_DIR/check-crew.sh" --print crew_dir 2>/dev/null)"; then
    [ -n "$value" ] && crew_dir="$value"
  fi
  if value="$(PROJECT_ROOT="$PROJECT_ROOT" bash "$SCRIPT_DIR/check-crew.sh" --print overlay_dir 2>/dev/null)"; then
    [ -n "$value" ] && overlay_dir="$value"
  fi
fi

changed_paths=""
changed=0
while IFS= read -r line; do
  [ -n "$line" ] || continue
  path="${line:3}"
  case "$path" in
    *' -> '*) path="${path##* -> }" ;;
  esac
  case "$path" in
    .crew | .crew/* | "$crew_dir" | "$crew_dir"/* | "$overlay_dir" | "$overlay_dir"/*) continue ;;
    AGENTS.md | roster.conf | skills.conf | scripts/verify.sh | .gitignore | .gitmodules) continue ;;
  esac
  changed=$((changed + 1))
  if [ "$changed" -le 10 ]; then
    changed_paths="${changed_paths}${changed_paths:+$'\n'}  $path"
  fi
done < <(git -c core.quotePath=false status --porcelain --untracked-files=all -- . 2>/dev/null)

if [ "$changed" -eq 0 ]; then
  printf 'no tracked changes to attribute.\n'
  exit 0
fi

open_brief=""
for brief in "$PROJECT_ROOT"/.crew/tasks/*/brief.md; do
  [ -f "$brief" ] || continue
  log="$(dirname -- "$brief")/assembly.md"
  if [ -f "$log" ] &&
    grep -qE '^[[:space:]]*\|[[:space:]]*Captain[[:space:]]*\|.*(ACCEPTED|CHANGES REQUESTED|BLOCKED)' "$log"; then
    continue
  fi
  open_brief="$brief"
  break
done

if [ -n "$open_brief" ]; then
  printf '%d changed path(s) attributed to %s\n' "$changed" "$open_brief"
  exit 0
fi

printf 'task: %d tracked file(s) changed with no open task brief.\n' "$changed"
printf '%s\n' "$changed_paths"
printf '\nEvery prompt goes through the Captain first (AGENTS.md § The routing gate):\n'
printf 'write .crew/tasks/<task>/brief.md before the first edit, or commit the\n'
printf 'change as part of a task you already briefed. If this work was done outside\n'
printf 'the team, say so in the final message; do not present it as complete.\n'
exit 1
