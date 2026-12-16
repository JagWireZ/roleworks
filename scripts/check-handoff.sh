#!/usr/bin/env bash
# Check that a handoff report carries the four slots docs/guardrails.md §6 names.
#
# Each slot is a literal shape accepted anywhere in the file, case-insensitive
# and with no heading required, so a chat export and a Markdown report both pass:
#
#   Verdict     a line starting `Verdict:` followed by PASS, FAIL or BLOCKED
#   Command     a line containing `exit <n>`, `exit=<n>` or `Exit status: <n>`,
#               where <n> is one digit
#   Not run     a line starting `Not run:` or `Not checked:`
#   Artifact    a line containing `.crew/tasks/<id>/<file>`
#
# `$? = 1` is deliberately not one of the accepted shapes, so the report
# templates pin one form (`exit=<n>`) and this check cannot decay into a prose
# parser. Run it on the report before handing off.
#
# usage: scripts/check-handoff.sh <report-file>
#
# Exit status: 0 all four slots are present; 1 at least one is missing, named in
# the output; 2 usage (no file, more than one argument, or not a readable file).
set -uo pipefail

usage() {
  printf 'usage: %s <report-file>\n\n' "$0"
  printf 'Checks a handoff report for the four slots in docs/guardrails.md.\n'
}

case "$#" in
  1) ;;
  *)
    usage >&2
    exit 2
    ;;
esac

file="$1"
if [ ! -f "$file" ] || [ ! -r "$file" ]; then
  printf 'error: not a readable file: %s\n' "$file" >&2
  exit 2
fi

missing=0
missing_slot() {
  missing=$((missing + 1))
  printf '  missing: %s\n' "$1"
}

grep -qiE '^[[:space:]]*Verdict:[[:space:]]*(PASS|FAIL|BLOCKED)' "$file" ||
  missing_slot 'Verdict: PASS, Verdict: FAIL or Verdict: BLOCKED'

grep -qiE '(exit[[:space:]]*=[[:space:]]*[0-9]|exit[[:space:]]+[0-9]|exit status:[[:space:]]*[0-9])([^0-9]|$)' "$file" ||
  missing_slot 'a command status: exit=<n>, exit <n> or Exit status: <n>'

grep -qiE '^[[:space:]]*(Not run|Not checked):' "$file" ||
  missing_slot 'Not run: or Not checked:'

grep -qE '\.crew/tasks/[^/[:space:]]+/[^/[:space:]]+' "$file" ||
  missing_slot 'an artifact path: .crew/tasks/<task>/<file>'

# Evidence table vocabulary: where a report carries a table with a
# `Coverage boundary` header, every row's Status must be exactly Passed, Failed
# or Skipped, and a Skipped row must give a reason in Evidence. Other tables are
# untouched.
invalid=0
trim() {
  local v="$1"
  v="${v#"${v%%[![:space:]]*}"}"
  v="${v%"${v##*[![:space:]]}"}"
  printf '%s' "$v"
}
in_evidence=0
while IFS= read -r line || [ -n "$line" ]; do
  case "$line" in
    \|*)
      if [ "$in_evidence" -eq 0 ] && printf '%s' "$line" | grep -q 'Coverage boundary'; then
        in_evidence=1
        continue
      fi
      [ "$in_evidence" -eq 1 ] || continue
      case "$line" in *---*) continue ;; esac
      IFS='|' read -r -a cells <<< "$line"
      status="$(trim "${cells[2]:-}")"
      evidence="$(trim "${cells[3]:-}")"
      case "$status" in
        Passed | Failed | Skipped) ;;
        *)
          invalid=$((invalid + 1))
          printf '  invalid evidence status: %s (use Passed, Failed or Skipped)\n' "$status"
          ;;
      esac
      if [ "$status" = "Skipped" ] && { [ -z "$evidence" ] || [ "$evidence" = "-" ]; }; then
        invalid=$((invalid + 1))
        printf '  skipped evidence row has no reason in Evidence\n'
      fi
      ;;
    *) in_evidence=0 ;;
  esac
done <"$file"
if [ "$invalid" -ne 0 ]; then
  missing=$((missing + 1))
fi

if [ "$missing" -ne 0 ]; then
  printf 'handoff: %s is missing %d slot(s).\n' "$file" "$missing"
  exit 1
fi

printf 'handoff: %s carries all four slots.\n' "$file"
