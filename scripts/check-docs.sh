#!/usr/bin/env bash
# Documentation invariants for a repository that claims "every path is
# documented". Checks relative links, the ADR index, the skill and role
# catalogs, the contract layout, and stale references to a retired checklist.
#
# Files: one list feeds the link and the reference scans. Inside a git worktree
# it is `git ls-files --cached --others --exclude-standard`, so git-ignored
# scratch is skipped while a document that was written but not yet staged is
# still checked; outside a worktree it falls back to `find` with the same skip
# list.
#
# Stale references: the rule is the retired-checklist shape, not a word. A line
# that names TEMP-CHECKLIST.md or TEMP-REVIEW-ACTIONS.md *and* carries a bare
# item ID such as H3 fails; a bare item ID with no checklist name is a warning,
# and a plain filename mention is allowed. docs/template-history/ is excluded:
# it is the record those references were retired from.
#
# Layout: crew mode is strict in both directions. Host mode follows
# `layout=` in roster.conf — unset, an unlisted top-level folder is a notice; set,
# every listed path must exist and every top-level folder must be listed.
#
# Modes (CREW_MODE):
#   crew (default)  this crew repository: every section runs against CREW_ROOT,
#                   the folder that ships this script.
#   host            a host project that keeps the crew in a subfolder: the host's
#                   own Markdown, ADR index, catalogs and layout are checked,
#                   crew_dir/ (default roleworks) and overlay_dir/ (default
#                   crew-local) are excluded from the link, ADR and reference
#                   scans, the crew's own catalogs are not required, and the
#                   host contract is AGENTS.md at the host root.
# With CREW_MODE unset the mode follows PROJECT_ROOT: the crew root means crew
# mode, any other root means host mode.
#
# Roots: PROJECT_ROOT (the environment variable wins, otherwise the parent of
# this script's folder) is the tree whose Markdown is scanned. CREW_ROOT — the
# folder that ships this script — holds the crew's own contract, docs/ and
# agents/, so the same script works when the crew sits in a host subfolder.
set -uo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd -P)" || exit 1
CREW_ROOT="$(cd -- "$SCRIPT_DIR/.." >/dev/null 2>&1 && pwd -P)" || exit 1
requested_root="${PROJECT_ROOT:-$CREW_ROOT}"
PROJECT_ROOT="$(cd -- "$requested_root" >/dev/null 2>&1 && pwd -P)" || {
  printf 'error: PROJECT_ROOT is not a directory: %s\n' "$requested_root" >&2
  exit 1
}
cd "$PROJECT_ROOT" || exit 1

if [ -n "${CREW_MODE:-}" ]; then
  mode="$CREW_MODE"
elif [ "$PROJECT_ROOT" = "$CREW_ROOT" ]; then
  mode=crew
else
  mode=host
fi
case "$mode" in
  crew | host) ;;
  *)
    printf 'error: CREW_MODE must be crew or host, got %s\n' "$mode" >&2
    exit 2
    ;;
esac

# The crew folder, the overlay and the layout are the host's content by
# delivery, not by authorship: their links and references belong to a crew-mode
# run. All three are read through the config validator so that this script, the
# host wrapper and the `crew` check cannot drift into three parsers. A missing
# config (exit 3) or a key with no value leaves the documented default.
crew_dir="roleworks"
overlay_dir="crew-local"
layout=""
if [ -f "$SCRIPT_DIR/check-crew.sh" ]; then
  for key in crew_dir overlay_dir layout; do
    printed="$(PROJECT_ROOT="$PROJECT_ROOT" bash "$SCRIPT_DIR/check-crew.sh" --print "$key" 2>/dev/null)"
    [ $? -eq 0 ] || continue
    [ -n "$printed" ] || continue
    case "$key" in
      crew_dir) crew_dir="$printed" ;;
      overlay_dir) overlay_dir="$printed" ;;
      layout) layout="$printed" ;;
    esac
  done
fi

fail=0
bad() { fail=$((fail + 1)); printf '  FAIL: %s\n' "$*"; }
section() { printf '%s:\n' "$1"; }

# One file list for the link and reference scans ----------------------------
# `git grep` alone would read the index, so a document a task just wrote would
# pass before it is staged; this list does not.
if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  use_git=1
else
  use_git=0
fi

md_files() {
  local p
  {
    if [ "$use_git" -eq 1 ]; then
      git ls-files -z --cached --others --exclude-standard | tr '\0' '\n' | grep -E '\.md$' || true
    else
      find . -name '*.md' | sed 's|^\./||'
    fi
  } | sort -u | while IFS= read -r p; do
    case "$p" in
      '' | .git/* | node_modules/* | .freebuff/*) continue ;;
    esac
    if [ "$mode" = "host" ]; then
      case "$p" in "$crew_dir"/* | "$overlay_dir"/*) continue ;; esac
    fi
    printf '%s\n' "$p"
  done
}

# Relative links ------------------------------------------------------------
section "links"
while IFS= read -r md; do
  dir="$(dirname "$md")"
  while IFS= read -r raw; do
    link="${raw#](}"
    link="${link%)}"
    case "$link" in
      '' | '#'* | http://* | https://* | mailto:* | *'<'* | *'>'*) continue ;;
    esac
    target="${link%%#*}"
    [ -n "$target" ] || continue
    [ -e "$dir/$target" ] || bad "$md: broken relative link $link"
  done < <(grep -oE '\]\([^)]*\)' "$md" 2>/dev/null || true)
done < <(md_files)

# Decision records ----------------------------------------------------------
section "decisions"
if [ "$mode" = "crew" ]; then
  decisions_root="$CREW_ROOT/docs/decisions"
else
  decisions_root="$PROJECT_ROOT/docs/decisions"
fi
index="$decisions_root/0001-record-decisions.md"
if [ -f "$index" ]; then
  while IFS= read -r adr; do
    n="$(basename "$adr" | cut -d- -f1)"
    grep -qE "^\| ${n} " "$index" || bad "ADR $adr is missing from the index"
  done < <(find "$decisions_root" -maxdepth 1 -name '[0-9][0-9][0-9][0-9]-*.md' | sort)

  while IFS= read -r n; do
    ls "$decisions_root/${n}"-*.md >/dev/null 2>&1 || bad "index row $n has no file"
  done < <(grep -oE '^\| [0-9]{4} ' "$index" | grep -oE '[0-9]{4}')
elif [ "$mode" = "crew" ] || [ -d "$decisions_root" ]; then
  bad "missing ADR index: $index"
else
  printf '  no docs/decisions/ in this host; nothing to check\n'
fi

# Skills catalog ------------------------------------------------------------
section "skills"
if [ "$mode" = "crew" ]; then
  skills_root="$CREW_ROOT/agents/skills"
else
  skills_root="$PROJECT_ROOT/agents/skills"
fi
skills_index="$skills_root/README.md"
# Skills live in tiers (core/, roles/, domains/); a legacy flat file is still
# accepted. stacks/ holds stack notes and is not part of the skill catalog.
skill_exists() {
  local name="$1" tier
  for tier in core roles domains; do
    [ -f "$skills_root/$tier/$name.md" ] && return 0
  done
  [ -f "$skills_root/$name.md" ]
}
if [ -f "$skills_index" ]; then
  for f in "$skills_root"/*.md "$skills_root"/*/*.md; do
    [ -e "$f" ] || continue
    case "$f" in "$skills_root"/stacks/* | "$skills_root"/*/README.md) continue ;; esac
    [ "$(basename "$f")" = "README.md" ] && continue
    name="$(basename "$f" .md)"
    grep -qE "^\| \`${name}\` " "$skills_index" || bad "skill $name is not in the catalog"
  done
  while IFS= read -r name; do
    skill_exists "$name" || bad "catalog lists missing skill $name"
  done < <(grep -oE '^\| `[a-z0-9-]+`' "$skills_index" | sed 's/^| `//; s/`$//')
elif [ "$mode" = "crew" ] || [ -d "$skills_root" ]; then
  bad "missing skills catalog: $skills_index"
else
  printf '  no agents/skills/ in this host; the crew catalog is not required\n'
fi

# Prompts catalog -----------------------------------------------------------
section "prompts"
if [ "$mode" = "crew" ]; then
  prompts_root="$CREW_ROOT/agents/prompts"
else
  prompts_root="$PROJECT_ROOT/agents/prompts"
fi
prompts_index="$prompts_root/README.md"
if [ -f "$prompts_index" ]; then
  for f in "$prompts_root"/*.md; do
    [ -e "$f" ] || continue
    name="$(basename "$f")"
    [ "$name" = "README.md" ] && continue
    grep -qF "(./$name)" "$prompts_index" || bad "prompt $name is not linked from the catalog"
  done
  while IFS= read -r target; do
    [ -f "$prompts_root/$target" ] || bad "prompt catalog links missing $target"
  done < <(grep -oE '\(\./[a-z-]+\.md\)' "$prompts_index" | tr -d '()' | sed 's|^\./||')
elif [ "$mode" = "crew" ] || [ -d "$prompts_root" ]; then
  bad "missing prompts catalog: $prompts_index"
else
  printf '  no agents/prompts/ in this host; the crew catalog is not required\n'
fi

# Role catalog --------------------------------------------------------------
section "roles"
if [ "$mode" = "crew" ]; then
  roles_root="$CREW_ROOT/agents/roles"
else
  roles_root="$PROJECT_ROOT/agents/roles"
fi
roles_index="$roles_root/README.md"
if [ -f "$roles_index" ]; then
  for f in "$roles_root"/*.md; do
    [ -e "$f" ] || continue
    name="$(basename "$f")"
    [ "$name" = "README.md" ] && continue
    grep -qF "(./$name)" "$roles_index" || bad "role $name is not linked from the catalog"
  done
  while IFS= read -r target; do
    [ -f "$roles_root/$target" ] || bad "role catalog links missing $target"
  done < <(grep -oE '\(\./[a-z-]+\.md\)' "$roles_index" | tr -d '()' | sed 's|^\./||')
elif [ "$mode" = "crew" ] || [ -d "$roles_root" ]; then
  bad "missing role catalog: $roles_index"
else
  printf '  no agents/roles/ in this host; the crew catalog is not required\n'
fi

# Contract layout -----------------------------------------------------------
section "layout"
if [ "$mode" = "crew" ]; then
  contract="$CREW_ROOT/CREW.md"
else
  contract="$PROJECT_ROOT/AGENTS.md"
fi
if [ -f "$contract" ]; then
  while IFS= read -r entry; do
    [ -e "$PROJECT_ROOT/$entry" ] || bad "contract layout lists missing path $entry"
  done < <(sed -nE 's/^[^[:space:]]*── ([^[:space:]]+).*/\1/p' "$contract")

  # A host chooses its own strictness with `layout=` in roster.conf; the crew is
  # strict in both directions. A listed path must exist, and with the key set
  # every top-level folder must be listed too (today's rule, now opt-in).
  if [ "$mode" = "host" ] && [ -n "$layout" ]; then
    for entry in $layout; do
      [ -e "$PROJECT_ROOT/$entry" ] || bad "layout lists missing path $entry"
    done
  fi

  for path in "$PROJECT_ROOT"/*/; do
    entry="$(basename "$path")"
    # Generated and tool-owned directories are not project layout: every Python
    # host grows __pycache__/ and caches the moment a check runs, and requiring
    # a contract line for each would make the docs check fail for no reason.
    case "$entry" in
      .git | node_modules | .freebuff | tmp) continue ;;
      .venv | venv | __pycache__ | .pytest_cache | .mypy_cache | .ruff_cache | *.egg-info) continue ;;
    esac
    if [ "$mode" = "host" ] &&
      { [ "$entry" = "$crew_dir" ] || [ "$entry" = "$overlay_dir" ]; }; then
      continue
    fi
    if [ "$mode" = "host" ] && [ -z "$layout" ]; then
      grep -qE "^[^[:space:]]*── ${entry}/" "$contract" ||
        printf '  notice: top-level path %s/ is not in the contract layout (set layout= in roster.conf to require it)\n' "$entry"
      continue
    fi
    if [ "$mode" = "host" ]; then
      case " $layout " in
        *" $entry "*) ;;
        *) bad "top-level path $entry/ is missing from layout= in roster.conf" ;;
      esac
      continue
    fi
    grep -qE "^[^[:space:]]*── ${entry}/" "$contract" ||
      bad "top-level path $entry/ is missing from the contract layout"
  done
elif [ "$mode" = "crew" ]; then
  bad "missing contract: $contract"
else
  printf '  no host contract at AGENTS.md; layout not checked\n'
fi

# Generated README guardrail summary ---------------------------------------
section "guardrail summary"
if [ "$mode" = "crew" ] && [ -f "$SCRIPT_DIR/gen-guardrail-summary.sh" ] && [ -f "$CREW_ROOT/README.md" ]; then
  if ! out="$(PROJECT_ROOT="$CREW_ROOT" bash "$SCRIPT_DIR/gen-guardrail-summary.sh" --check 2>&1)"; then
    bad "$out"
  fi
fi

# Stale references ----------------------------------------------------------
section "references"
while IFS= read -r md; do
  case "$md" in
    '' | docs/template-history/*) continue ;;
  esac
  lineno=0
  while IFS= read -r line || [ -n "$line" ]; do
    lineno=$((lineno + 1))
    printf '%s\n' "$line" | grep -qE '\bH[0-9]{1,2}\b' || continue
    case "$line" in
      *TEMP-CHECKLIST.md* | *TEMP-REVIEW-ACTIONS.md*)
        bad "stale checklist reference: $md:$lineno: $line"
        ;;
      *)
        printf '  warning: bare item ID with no checklist name: %s:%s: %s\n' "$md" "$lineno" "$line"
        ;;
    esac
  done <"$md"
done < <(md_files)

if [ "$fail" -ne 0 ]; then
  printf 'docs (%s mode): %d problem(s).\n' "$mode" "$fail"
  exit 1
fi

printf 'docs (%s mode): links, decisions, catalogs, layout, guardrail summary and references are consistent.\n' "$mode"
