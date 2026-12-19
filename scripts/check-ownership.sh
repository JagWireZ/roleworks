#!/usr/bin/env bash
# Opt-in CODEOWNERS coverage check (docs/decisions and Workstream 8a).
#
# A host that configures CODEOWNERS can run this check to confirm the file
# covers the paths whose changes need a human owner: acceptance tests, `scripts/`,
# `scripts/verify.d/`, CI config, `roster.conf` and `AGENTS.md`.
#
# verify.sh runs this check only when a CODEOWNERS file exists
# (`.github/CODEOWNERS`, `CODEOWNERS` or `docs/CODEOWNERS`), so hosts without
# CODEOWNERS do not fail by default. Calling it explicitly with no file exits 1.
#
# usage: scripts/check-ownership.sh [--file PATH]
#
# Exit status: 0 every required path is covered by an owned CODEOWNERS pattern;
# 1 missing CODEOWNERS, a malformed line, or an uncovered required path;
# 2 usage.
set -uo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd -P)" || exit 1
requested_root="${PROJECT_ROOT:-$SCRIPT_DIR/..}"
PROJECT_ROOT="$(cd -- "$requested_root" >/dev/null 2>&1 && pwd -P)" || {
  printf 'error: PROJECT_ROOT is not a directory: %s\n' "$requested_root" >&2
  exit 2
}
cd "$PROJECT_ROOT" || exit 2

usage() {
  printf 'usage: %s [--file PATH]\n\n' "$0"
  printf 'Checks that CODEOWNERS covers acceptance tests, scripts, CI, roster.conf and AGENTS.md.\n'
}
file=""
while [ "$#" -gt 0 ]; do
  case "$1" in
    --file)
      [ "$#" -ge 2 ] || { printf 'error: --file needs a path\n' >&2; exit 2; }
      file="$2"
      shift 2
      ;;
    --file=*)
      file="${1#--file=}"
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

if [ -z "$file" ]; then
  for candidate in .github/CODEOWNERS CODEOWNERS docs/CODEOWNERS; do
    if [ -f "$PROJECT_ROOT/$candidate" ]; then
      file="$PROJECT_ROOT/$candidate"
      break
    fi
  done
fi
if [ -z "$file" ] || [ ! -f "$file" ]; then
  printf 'ownership: no CODEOWNERS file found (.github/CODEOWNERS, CODEOWNERS or docs/CODEOWNERS).\n'
  printf 'Copy agents/templates/CODEOWNERS.host from the crew, or run this check only where CODEOWNERS is configured.\n'
  exit 1
fi
case "$file" in
  /*) ;;
  *) file="$PROJECT_ROOT/$file" ;;
esac
if [ ! -f "$file" ]; then
  printf 'ownership: CODEOWNERS file not found: %s\n' "$file"
  exit 1
fi

# Parse <pattern> <owner...>; comments and blank lines are skipped. A pattern
# with no owner is malformed: it looks protected but requests no review.
patterns=()
owners=()
lineno=0
malformed=0
while IFS= read -r raw || [ -n "$raw" ]; do
  lineno=$((lineno + 1))
  line="${raw%%#*}"
  line="$(printf '%s' "$line" | sed 's/^[[:space:]]*//; s/[[:space:]]*$//')"
  [ -n "$line" ] || continue
  pattern="${line%%[[:space:]]*}"
  owner_rest="${line#"$pattern"}"
  owner_rest="${owner_rest#"${owner_rest%%[![:space:]]*}"}"
  if [ -z "$owner_rest" ]; then
    printf '  FAIL: %s:%d: pattern %s has no owner\n' "${file#"$PROJECT_ROOT"/}" "$lineno" "$pattern"
    malformed=$((malformed + 1))
    continue
  fi
  patterns+=("$pattern")
  owners+=("$owner_rest")
done <"$file"

pattern_matches() {
  local path="$1" pat="$2"
  pat="${pat#/}"
  case "$pat" in
    */)
      [[ "$path" == "$pat"* ]]
      ;;
    *'*'*)
      # shellcheck disable=SC2053 # glob on purpose
      [[ "$path" == $pat || "$path" == $pat/* ]]
      ;;
    *)
      [[ "$path" == "$pat" || "$path" == "$pat/"* ]]
      ;;
  esac
}

required=(
  "scripts/verify.sh"
  "scripts/verify.d/example.sh"
  "roster.conf"
  "AGENTS.md"
  ".github/workflows/verify.yml"
  ".gitlab-ci.yml"
  "tests/acceptance/example.test.ts"
)

uncovered=0
for req in "${required[@]}"; do
  covered=0
  i=0
  while [ "$i" -lt "${#patterns[@]}" ]; do
    if pattern_matches "$req" "${patterns[$i]}"; then
      covered=1
      break
    fi
    i=$((i + 1))
  done
  if [ "$covered" -eq 0 ]; then
    printf '  FAIL: no CODEOWNERS pattern covers required path %s\n' "$req"
    uncovered=$((uncovered + 1))
  fi
done

if [ "$malformed" -ne 0 ] || [ "$uncovered" -ne 0 ]; then
  printf 'ownership: %s has %d malformed line(s) and %d uncovered required path(s).\n' \
    "${file#"$PROJECT_ROOT"/}" "$malformed" "$uncovered"
  printf 'Copy or adapt agents/templates/CODEOWNERS.host, replacing @your-org/maintainers.\n'
  exit 1
fi
printf 'ownership: %s covers scripts, CI, acceptance tests, roster.conf and AGENTS.md with owners.\n' \
  "${file#"$PROJECT_ROOT"/}"
exit 0
