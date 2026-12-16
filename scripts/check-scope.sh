#!/usr/bin/env bash
# Diff-scope check: fail when a changed file is outside the allowed paths.
#
# usage: scripts/check-scope.sh [--base REF] PATH...
#
# PATH may be a file, a directory (allow everything below it), or a shell glob.
# Base precedence: --base, then $SCOPE_BASE, then the merge base with
# origin/master, then master (docs/decisions/0004).
#
# Changed means: anything that differs from the base, plus untracked files, so
# the check holds before a commit exists. Paths are read from git unquoted
# (core.quotepath=false) so a non-ASCII filename is matched on its real name.
#
# Crew infrastructure is outside the scope check: `.crew/` scratch, the pinned
# crew folder and the overlay folder are excluded, and their paths are read from
# check-crew.sh --print so the exclusion matches check-task.sh. Excluded paths
# are printed under `ignored:` when present, never dropped silently. Product
# paths stay strict: anything else outside PATH fails.
# Roots: PROJECT_ROOT (the environment variable wins, otherwise the parent of
# this script's folder) is the repository the check acts on. Every git call runs
# as `git -C "$PROJECT_ROOT"`, so a crew that lives in a subfolder checks the
# host repository rather than its own.
set -uo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd -P)" || exit 1
requested_root="${PROJECT_ROOT:-$SCRIPT_DIR/..}"
PROJECT_ROOT="$(cd -- "$requested_root" >/dev/null 2>&1 && pwd -P)" || {
  printf 'error: PROJECT_ROOT is not a directory: %s\n' "$requested_root" >&2
  exit 1
}
cd "$PROJECT_ROOT" || exit 1

usage() {
  printf 'usage: %s [--base REF] PATH...\n\n' "$0"
  printf 'Fails when a changed file is outside PATH (file, directory, or glob).\n'
  printf 'Base precedence: --base, $SCOPE_BASE, merge-base HEAD origin/master, master.\n'
}

base="${SCOPE_BASE:-}"
allowed=()

while [ "$#" -gt 0 ]; do
  case "$1" in
    --base)
      [ "$#" -ge 2 ] || { printf 'error: --base needs a ref\n' >&2; exit 2; }
      base="$2"
      shift 2
      ;;
    --base=*)
      base="${1#--base=}"
      shift
      ;;
    -h | --help)
      usage
      exit 0
      ;;
    -*)
      printf 'error: unknown option: %s\n' "$1" >&2
      usage >&2
      exit 2
      ;;
    *)
      allowed+=("$1")
      shift
      ;;
  esac
done

if [ "${#allowed[@]}" -eq 0 ]; then
  printf 'error: at least one allowed path is required\n' >&2
  usage >&2
  exit 2
fi

if ! git -C "$PROJECT_ROOT" rev-parse --git-dir >/dev/null 2>&1; then
  printf 'error: not a git repository\n' >&2
  exit 1
fi

# Crew infrastructure paths come from the one config parser, like check-task.sh.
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

# The task brief records a baseline commit; a branch's merge base is the safe
# default. Falling back to plain master lets the check pass vacuously on the
# default branch, which is the failure this resolution exists to prevent.
if [ -z "$base" ]; then
  if git -C "$PROJECT_ROOT" rev-parse --verify --quiet origin/master >/dev/null 2>&1; then
    base="$(git -C "$PROJECT_ROOT" merge-base HEAD origin/master 2>/dev/null || printf 'origin/master')"
  elif git -C "$PROJECT_ROOT" rev-parse --verify --quiet master >/dev/null 2>&1; then
    base="master"
  elif git -C "$PROJECT_ROOT" rev-parse --verify --quiet origin/HEAD >/dev/null 2>&1; then
    base="$(git -C "$PROJECT_ROOT" rev-parse --abbrev-ref origin/HEAD)"
  else
    base="master"
  fi
fi

if ! git -C "$PROJECT_ROOT" rev-parse --verify --quiet "$base^{commit}" >/dev/null; then
  printf 'error: base ref "%s" does not exist; pass --base REF\n' "$base" >&2
  exit 1
fi

is_allowed() {
  local file="$1" pattern
  shift
  for pattern in "$@"; do
    # The right side stays unquoted inside [[ ]] so wildcards in the pattern
    # keep their meaning; quoting it would make every glob a literal string.
    # A directory pattern also allows everything below it.
    # shellcheck disable=SC2053 # unquoted on purpose: these are globs
    if [[ "$file" == $pattern || "$file" == "${pattern%/}"/* ]]; then
      return 0
    fi
  done
  return 1
}

# Collect changed paths NUL-delimited, so spaces and non-ASCII bytes survive.
# Deduplicate by hand: `sort -z` is GNU-only, and this stays within bash. Crew
# infrastructure paths are split into their own list so the exclusion is
# visible under `ignored:`.
changed=()
ignored=()
add_unique() {
  local list_name="$1" value="$2" i=0
  local -n list="$list_name"
  while [ "$i" -lt "${#list[@]}" ]; do
    if [ "${list[$i]}" = "$value" ]; then return 0; fi
    i=$((i + 1))
  done
  list+=("$value")
}

while IFS= read -r -d '' file; do
  [ -n "$file" ] || continue
  case "$file" in
    .crew | .crew/* | "$crew_dir" | "$crew_dir"/* | "$overlay_dir" | "$overlay_dir"/*)
      add_unique ignored "$file"
      continue
      ;;
  esac
  add_unique changed "$file"
done < <(
  {
    git -C "$PROJECT_ROOT" -c core.quotepath=false diff --name-only -z "$base" --
    git -C "$PROJECT_ROOT" -c core.quotepath=false ls-files --others --exclude-standard -z
  }
)

if [ "${#ignored[@]}" -ne 0 ]; then
  printf 'ignored: %d crew infrastructure path(s) outside the scope check:\n' "${#ignored[@]}"
  printf '  %s\n' "${ignored[@]}"
fi

if [ "${#changed[@]}" -eq 0 ]; then
  head_sha="$(git -C "$PROJECT_ROOT" rev-parse HEAD 2>/dev/null || true)"
  base_sha="$(git -C "$PROJECT_ROOT" rev-parse "$base^{commit}" 2>/dev/null || true)"
  if [ -n "$head_sha" ] && [ "$head_sha" = "$base_sha" ] &&
    [ -z "$(git -C "$PROJECT_ROOT" status --porcelain)" ]; then
    printf 'error: scope check has nothing to compare: %s is HEAD and the tree is clean.\n' "$base" >&2
    printf 'Run the task on a branch, or pass --base <sha> from the task brief.\n' >&2
    printf 'A green scope check on the base branch proves nothing.\n' >&2
    exit 1
  fi
  if [ "${#ignored[@]}" -ne 0 ]; then
    printf 'scope: no product changes against %s (%d ignored path(s))\n' \
      "$base" "${#ignored[@]}"
  else
    printf 'scope: no changed files against %s\n' "$base"
  fi
  exit 0
fi

total=0
outside=()
for file in "${changed[@]}"; do
  [ -n "$file" ] || continue
  total=$((total + 1))
  if ! is_allowed "$file" "${allowed[@]}"; then
    outside+=("$file")
  fi
done

if [ "${#outside[@]}" -ne 0 ]; then
  printf 'scope: %d of %d changed file(s) outside the allowed paths:\n' \
    "${#outside[@]}" "$total"
  printf '  %s\n' "${outside[@]}"
  printf 'allowed:\n'
  printf '  %s\n' "${allowed[@]}"
  printf 'If the change is legitimate, widen the path set with the human owner.\n'
  exit 1
fi

if [ "${#ignored[@]}" -ne 0 ]; then
  printf 'scope: %d changed file(s), all inside the allowed paths (%d ignored)\n' \
    "$total" "${#ignored[@]}"
else
  printf 'scope: %d changed file(s), all inside the allowed paths\n' "$total"
fi
