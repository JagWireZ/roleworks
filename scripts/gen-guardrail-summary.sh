#!/usr/bin/env bash
# Generate the README enforcement summary from the registry in
# docs/guardrails.md, so the two cannot drift.
#
# usage: scripts/gen-guardrail-summary.sh [--write | --check]
#
#   (no flag)  print the generated table to stdout
#   --write    replace the table between the guardrails markers in README.md
#   --check    exit 1 when README.md's table differs from the registry
#
# The registry is parsed, not guessed: each `### N. Area` heading is a row and
# each `- **Rule.**` bullet's enforcement marker (Enforced / Documented /
# Advisory) decides the column. A rule with no marker is reported as Documented
# so a missing level is visible in review rather than dropped.
set -uo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd -P)" || exit 1
ROOT="${PROJECT_ROOT:-$SCRIPT_DIR/..}"
ROOT="$(cd -- "$ROOT" >/dev/null 2>&1 && pwd -P)" || {
  printf 'error: PROJECT_ROOT is not a directory: %s\n' "$ROOT" >&2
  exit 1
}
registry="$ROOT/docs/guardrails.md"
readme="$ROOT/README.md"
begin='<!-- guardrails:begin -->'
end='<!-- guardrails:end -->'

if [ ! -f "$registry" ]; then
  printf 'error: registry not found: %s\n' "$registry" >&2
  exit 1
fi

mode="stdout"
case "${1:-}" in
  "") ;;
  --write) mode="write" ;;
  --check) mode="check" ;;
  -h | --help)
    sed -n '2,14p' "$0" | sed 's/^# \{0,1\}//'
    exit 0
    ;;
  *)
    printf 'error: unknown argument: %s\n' "$1" >&2
    exit 2
    ;;
esac

table="$(awk '
function flush_rule(   text, lower, ie, id, ia, pos, level, title) {
  if (rule_title == "") return
  text = rule_block
  lower = tolower(text)
  ie = index(lower, "enforced")
  id = index(lower, "documented")
  ia = index(lower, "advisory")
  level = "Documented"
  pos = 0
  if (ie > 0) { level = "Enforced"; pos = ie }
  if (id > 0 && (pos == 0 || id < pos)) { level = "Documented"; pos = id }
  if (ia > 0 && (pos == 0 || ia < pos)) { level = "Advisory"; pos = ia }
  title = rule_title
  gsub(/\|/, "\\|", title)
  if (level == "Enforced") enf[area_no] = enf[area_no] (enf[area_no] == "" ? "" : "; ") title
  else doc[area_no] = doc[area_no] (doc[area_no] == "" ? "" : "; ") title
  rule_title = ""
  rule_block = ""
}
/^### [0-9]+\. / {
  flush_rule()
  area_no++
  area_name[area_no] = $0
  sub(/^### /, "", area_name[area_no])
  next
}
/^- \*\*/ {
  flush_rule()
  rule_title = $0
  sub(/^- \*\*/, "", rule_title)
  sub(/\*\*.*$/, "", rule_title)
  gsub(/`/, "", rule_title)
  sub(/[.:]$/, "", rule_title)
  rule_block = $0 "\n"
  next
}
{
  if (rule_title != "") rule_block = rule_block $0 "\n"
}
END {
  flush_rule()
  print "| Area | Enforced | Documented / advisory |"
  print "| --- | --- | --- |"
  for (i = 1; i <= area_no; i++) {
    if (area_name[i] == "") continue
    e = enf[i] == "" ? "—" : enf[i]
    d = doc[i] == "" ? "—" : doc[i]
    printf "| %s | %s | %s |\n", area_name[i], e, d
  }
}
' "$registry")"

case "$mode" in
  stdout)
    printf '%s\n' "$table"
    ;;
  write)
    if [ ! -f "$readme" ]; then
      printf 'error: README not found: %s\n' "$readme" >&2
      exit 1
    fi
    if ! grep -qF "$begin" "$readme" || ! grep -qF "$end" "$readme"; then
      printf 'error: README.md is missing %s / %s markers\n' "$begin" "$end" >&2
      exit 1
    fi
    tmp="$(mktemp "${TMPDIR:-/tmp}/roleworks-readme.XXXXXX")" || exit 1
    TABLE="$table" awk -v begin="$begin" -v end="$end" '
      $0 == begin { print; print ENVIRON["TABLE"]; skip = 1; next }
      $0 == end { skip = 0; print; next }
      !skip { print }
    ' "$readme" >"$tmp" || { rm -f "$tmp"; exit 1; }
    mv "$tmp" "$readme" || exit 1
    printf 'updated README guardrail summary from %s\n' "$registry"
    ;;
  check)
    if [ ! -f "$readme" ]; then
      printf 'error: README not found: %s\n' "$readme" >&2
      exit 1
    fi
    if ! grep -qF "$begin" "$readme" || ! grep -qF "$end" "$readme"; then
      printf 'README guardrail summary is missing markers (%s / %s); run scripts/gen-guardrail-summary.sh --write\n' "$begin" "$end" >&2
      exit 1
    fi
    current="$(awk -v begin="$begin" -v end="$end" '
      $0 == begin { inblock = 1; next }
      $0 == end { inblock = 0; exit }
      inblock { print }
    ' "$readme")"
    if [ "$current" != "$table" ]; then
      printf 'README guardrail summary is stale; run scripts/gen-guardrail-summary.sh --write\n' >&2
      exit 1
    fi
    printf 'README guardrail summary matches docs/guardrails.md\n'
    ;;
esac
