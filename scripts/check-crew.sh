#!/usr/bin/env bash
# Validate a host's roster.conf against the crew folder and the overlay.
# Schema, keys and every message this script can print: docs/crew-config.md.
#
# Exit status: 0 the config is valid; 1 at least one problem, each naming the
# file and the offending line; 3 no config at all, which verify.sh counts as
# skipped and never as a pass; 2 PROJECT_ROOT is not a directory.
#
# usage: scripts/check-crew.sh [--print <key>]
#
#   --print KEY    print one effective value (crew_dir, overlay_dir, layout,
#                  roles, stack_notes, max_attempts, max_turns) and exit 0, or
#                  exit 3 with no config. Other
#                  scripts read the config this way instead of growing their own
#                  parser; an unknown key is exit 2.
#
# Roots: PROJECT_ROOT (the environment variable wins, otherwise the parent of
# this script's folder) is the host whose config is validated. The crew's roles,
# skills and stack notes are read from <PROJECT_ROOT>/<crew_dir>/, and the
# optional overlay from <PROJECT_ROOT>/<overlay_dir>/; a name present in both
# resolves to the overlay. Nothing here calls git, so the same file works in a
# submodule, a clone and a plain copy.
set -uo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd -P)" || exit 1
requested_root="${PROJECT_ROOT:-$SCRIPT_DIR/..}"
PROJECT_ROOT="$(cd -- "$requested_root" >/dev/null 2>&1 && pwd -P)" || {
  printf 'error: PROJECT_ROOT is not a directory: %s\n' "$requested_root" >&2
  exit 2
}
cd "$PROJECT_ROOT" || exit 2

print_key=""
while [ "$#" -gt 0 ]; do
  case "$1" in
    --print)
      [ "$#" -ge 2 ] || {
        printf 'error: --print needs a key\n' >&2
        exit 2
      }
      print_key="$2"
      shift 2
      ;;
    --print=*)
      print_key="${1#--print=}"
      shift
      ;;
    -h | --help)
      printf 'usage: %s [--print <key>]\n\n' "$0"
      printf 'Validates roster.conf, or prints one key and exits.\n'
      exit 0
      ;;
    *)
      printf 'error: unknown argument: %s\n' "$1" >&2
      exit 2
      ;;
  esac
done
print_mode=0
[ -n "$print_key" ] && print_mode=1

config="$PROJECT_ROOT/roster.conf"
if [ ! -f "$config" ]; then
  if [ "$print_mode" -eq 1 ]; then
    printf 'no roster.conf at %s\n' "$config" >&2
  else
    printf 'no roster.conf at %s; the crew check has nothing to validate (skipped).\n' "$config"
  fi
  exit 3
fi

fail=0

# bad <line> <problem> [raw line] -- a problem tied to a parsed line.
# With --print the file is read quietly: the caller wants one value, and the
# `crew` check is what reports problems with the file as a whole.
bad() {
  [ "$print_mode" -eq 0 ] || return 0
  fail=$((fail + 1))
  printf '  FAIL: roster.conf:%s: %s' "$1" "$2"
  [ -n "${3:-}" ] && printf ' -- %s' "$3"
  printf '\n'
}

# problem <text> -- a problem with the file as a whole (a missing key, say).
problem() {
  [ "$print_mode" -eq 0 ] || return 0
  fail=$((fail + 1))
  printf '  FAIL: roster.conf: %s\n' "$1"
}

# at_line <line> <raw> <text> -- name the line when there is one, else the file.
at_line() {
  local line="$1" raw="$2"
  shift 2
  if [ -n "$line" ]; then
    bad "$line" "$*" "$raw"
  else
    problem "$*"
  fi
}

trim() {
  local v="$1"
  v="${v#"${v%%[![:space:]]*}"}"
  v="${v%"${v##*[![:space:]]}"}"
  printf '%s' "$v"
}

count_words() {
  local n=0 w
  for w in $1; do n=$((n + 1)); done
  printf '%s' "$n"
}

crew_dir="roleworks"
overlay_dir="crew-local"
layout=""
roles=""
model_entries=""
stack_notes=""
max_attempts=""
max_turns=""
line_crew_dir=""
raw_crew_dir=""
line_overlay_dir=""
raw_overlay_dir=""
line_layout=""
raw_layout=""
line_roles=""
raw_roles=""
line_stack_notes=""
raw_stack_notes=""
line_max_attempts=""
raw_max_attempts=""
line_max_turns=""
raw_max_turns=""
skill_entries=""
seen_keys=" "

lineno=0
while IFS= read -r raw || [ -n "$raw" ]; do
  lineno=$((lineno + 1))
  line="$(trim "$raw")"
  [ -n "$line" ] || continue
  case "$line" in '#'*) continue ;; esac

  case "$line" in
    *=*) ;;
    *)
      bad "$lineno" "line is neither a comment nor key=value" "$raw"
      continue
      ;;
  esac

  key="$(trim "${line%%=*}")"
  value="$(trim "${line#*=}")"

  case "$key" in
    '' | *[!A-Za-z0-9._-]*)
      bad "$lineno" "malformed key '$key'" "$raw"
      continue
      ;;
  esac

  case " $seen_keys " in
    *" $key "*)
      bad "$lineno" "duplicate key '$key'" "$raw"
      continue
      ;;
  esac
  seen_keys="$seen_keys$key "

  case "$key" in
    # Legacy: the tag is the version now, so an older host's key is accepted
    # and ignored instead of failing the check after an upgrade.
    crew_version) ;;
    crew_dir | overlay_dir | roles | stack_notes | max_attempts | max_turns | layout | skills.all | skills.*) ;;
    model.all | model.*) ;;
    *)
      bad "$lineno" "unknown key '$key'" "$raw"
      continue
      ;;
  esac

  case "$key" in
    crew_dir | overlay_dir | max_attempts | max_turns)
      case "$value" in
        '')
          bad "$lineno" "$key needs a value" "$raw"
          continue
          ;;
        *' '*)
          bad "$lineno" "$key takes one value, not a list" "$raw"
          continue
          ;;
      esac
      ;;
  esac

  case "$key" in
    model.all | model.*)
      case "$value" in
        '')
          bad "$lineno" "$key needs a value" "$raw"
          continue
          ;;
        *' '*)
          bad "$lineno" "$key takes one word, not a list" "$raw"
          continue
          ;;
      esac
      ;;
  esac

  case "$value" in
    *://*)
      bad "$lineno" 'values may not contain URLs' "$raw"
      continue
      ;;
  esac
  case " $value " in
    *' /'*)
      bad "$lineno" 'values may not be absolute paths' "$raw"
      continue
      ;;
    *' ..'*)
      bad "$lineno" 'values may not point outside the project' "$raw"
      continue
      ;;
  esac

  case "$key" in
    model.all | model.*)
      # A label for the harness, not a setting the crew can apply: validated as
      # one word and a known role, never as a model name (docs/crew-config.md).
      model_entries="${model_entries}${key#model.}"$'\x1f'"${lineno}"$'\x1f'"${raw}"$'\n'
      ;;
    crew_dir)
      crew_dir="$value"
      line_crew_dir="$lineno"
      raw_crew_dir="$raw"
      ;;
    overlay_dir)
      overlay_dir="$value"
      line_overlay_dir="$lineno"
      raw_overlay_dir="$raw"
      ;;
    layout)
      # A list of top-level paths. Each entry is one word: whitespace, URLs,
      # absolute paths and `..` are already refused above. A trailing slash is
      # normalized so `src/` and `src` compare equal.
      for word in $value; do
        entry="$word"
        while [ "${entry%/}" != "$entry" ]; do entry="${entry%/}"; done
        [ -n "$entry" ] || continue
        layout="${layout:+$layout }$entry"
      done
      line_layout="$lineno"
      raw_layout="$raw"
      ;;
    roles)
      roles="$value"
      line_roles="$lineno"
      raw_roles="$raw"
      ;;
    stack_notes)
      stack_notes="$value"
      line_stack_notes="$lineno"
      raw_stack_notes="$raw"
      ;;
    max_attempts)
      max_attempts="$value"
      line_max_attempts="$lineno"
      raw_max_attempts="$raw"
      ;;
    max_turns)
      max_turns="$value"
      line_max_turns="$lineno"
      raw_max_turns="$raw"
      ;;
    skills.*)
      skill_entries="${skill_entries}${key#skills.}"$'\x1f'"${value}"$'\x1f'"${lineno}"$'\x1f'"${raw}"$'\n'
      ;;
  esac
done <"$config"

# --print <key>: one effective value, so no caller grows a second parser. ------
if [ "$print_mode" -eq 1 ]; then
  case "$print_key" in
    crew_dir) printf '%s\n' "$crew_dir" ;;
    overlay_dir) printf '%s\n' "$overlay_dir" ;;
    layout) printf '%s\n' "$layout" ;;
    roles) printf '%s\n' "$roles" ;;
    stack_notes) printf '%s\n' "$stack_notes" ;;
    max_attempts) printf '%s\n' "$max_attempts" ;;
    max_turns) printf '%s\n' "$max_turns" ;;
    *)
      printf 'error: --print takes a known key, got %s\n' "$print_key" >&2
      exit 2
      ;;
  esac
  exit 0
fi

# Required keys --------------------------------------------------------------
[ -n "$roles" ] ||
  problem 'roles is required: a roster with no roles staffs nobody'

# Crew folder ----------------------------------------------------------------
crew_root="$PROJECT_ROOT/$crew_dir"
crew_present=1
if [ ! -d "$crew_root" ]; then
  crew_present=0
  at_line "$line_crew_dir" "$raw_crew_dir" "crew_dir '$crew_dir' does not exist"
fi

# Roles and the Inspector floor ---------------------------------------------
if [ "$crew_present" -eq 1 ] && [ -n "$roles" ]; then
  for role in $roles; do
    case "$role" in
      *[!a-z0-9-]*)
        bad "$line_roles" "malformed role name '$role'" "$raw_roles"
        continue
        ;;
    esac
    if [ ! -f "$crew_root/agents/roles/$role.md" ] &&
      [ ! -f "$PROJECT_ROOT/$overlay_dir/agents/roles/$role.md" ]; then
      bad "$line_roles" "role '$role' has no agents/roles/$role.md and no overlay file" "$raw_roles"
    fi
  done

  case " $roles " in
    *" builder "*)
      case " $roles " in
        *" inspector "*) ;;
        *) bad "$line_roles" 'builder is enabled without inspector (the Inspector floor)' "$raw_roles" ;;
      esac
      ;;
  esac
fi

# Model labels: one word, and the role must be enabled ----------------------
if [ -n "$model_entries" ]; then
  while IFS=$'\x1f' read -r model_role model_line model_raw; do
    [ -n "$model_role" ] || continue
    [ "$model_role" = "all" ] && continue
    case "$model_role" in
      *[!a-z0-9-]*)
        bad "$model_line" "malformed role name in model.$model_role" "$model_raw"
        continue
        ;;
    esac
    case " $roles " in
      *" $model_role "*) ;;
      *) bad "$model_line" "model.$model_role names a role that 'roles' does not enable" "$model_raw" ;;
    esac
  done <<<"$model_entries"
fi

# Skills: existence, then the declared owner role ---------------------------
skill_count=0
if [ "$crew_present" -eq 1 ] && [ -n "$skill_entries" ]; then
  while IFS=$'\x1f' read -r skill_role skill_value skill_line skill_raw; do
    [ -n "$skill_role" ] || continue
    if [ -z "$skill_value" ]; then
      bad "$skill_line" "skills.$skill_role needs at least one skill" "$skill_raw"
      continue
    fi
    if [ "$skill_role" != "all" ]; then
      case " $roles " in
        *" $skill_role "*) ;;
        *)
          bad "$skill_line" "skills.$skill_role names a role that 'roles' does not enable" "$skill_raw"
          continue
          ;;
      esac
    fi
    for skill in $skill_value; do
      skill_count=$((skill_count + 1))
      skill_file=""
      if [ -f "$PROJECT_ROOT/$overlay_dir/agents/skills/$skill.md" ]; then
        skill_file="$PROJECT_ROOT/$overlay_dir/agents/skills/$skill.md"
      elif [ -f "$crew_root/agents/skills/$skill.md" ]; then
        skill_file="$crew_root/agents/skills/$skill.md"
      fi
      if [ -z "$skill_file" ]; then
        bad "$skill_line" "skill '$skill' has no agents/skills/$skill.md and no overlay file" "$skill_raw"
        continue
      fi

      block="$(sed -n '/<!-- crew-skill/,/-->/p' "$skill_file")"
      if [ -z "$block" ]; then
        bad "$skill_line" "skill '$skill' has no <!-- crew-skill --> header" "$skill_raw"
        continue
      fi
      owner="$(printf '%s\n' "$block" |
        sed -n 's/^[[:space:]]*owner[[:space:]]*:[[:space:]]*//p' | sed -n '1p')"
      stacks="$(printf '%s\n' "$block" |
        sed -n 's/^[[:space:]]*stacks[[:space:]]*:[[:space:]]*//p' | sed -n '1p')"
      if [ -z "$owner" ]; then
        bad "$skill_line" "skill '$skill' has no owner: line in its header" "$skill_raw"
        continue
      fi
      case "$owner" in
        *[!a-z0-9\ -]*)
          bad "$skill_line" "skill '$skill' declares a malformed owner: '$owner'" "$skill_raw"
          continue
          ;;
      esac
      if [ -z "$stacks" ]; then
        bad "$skill_line" "skill '$skill' has no stacks: line in its header" "$skill_raw"
        continue
      fi
      if [ "$skill_role" != "all" ] && [ "$owner" != "any" ]; then
        case " $owner " in
          *" $skill_role "*) ;;
          *)
            bad "$skill_line" "skill '$skill' declares owner '$owner', but skills.$skill_role lists it" "$skill_raw"
            continue
            ;;
        esac
      fi
    done
  done <<<"$skill_entries"
fi

# Stack notes ---------------------------------------------------------------
if [ "$crew_present" -eq 1 ] && [ -n "$stack_notes" ]; then
  for note in $stack_notes; do
    if [ ! -f "$crew_root/agents/skills/stacks/$note.md" ] &&
      [ ! -f "$PROJECT_ROOT/$overlay_dir/agents/skills/stacks/$note.md" ]; then
      bad "$line_stack_notes" \
        "stack note '$note' has no agents/skills/stacks/$note.md and no overlay file" "$raw_stack_notes"
    fi
  done
fi

# Limits: numbers, and never above the guardrail ceiling ---------------------
if [ -n "$max_attempts" ]; then
  case "$max_attempts" in
    *[!0-9]*)
      bad "$line_max_attempts" "max_attempts must be a number, got '$max_attempts'" "$raw_max_attempts"
      ;;
    *)
      if [ "$max_attempts" -gt 3 ]; then
        bad "$line_max_attempts" "max_attempts $max_attempts exceeds the guardrail ceiling of 3" "$raw_max_attempts"
      fi
      ;;
  esac
fi
if [ -n "$max_turns" ]; then
  case "$max_turns" in
    *[!0-9]*)
      bad "$line_max_turns" "max_turns must be a number, got '$max_turns'" "$raw_max_turns"
      ;;
    *)
      if [ "$max_turns" -gt 40 ]; then
        bad "$line_max_turns" "max_turns $max_turns exceeds the guardrail ceiling of 40" "$raw_max_turns"
      fi
      ;;
  esac
fi

if [ "$fail" -ne 0 ]; then
  printf 'crew: %d problem(s) in roster.conf.\n' "$fail"
  exit 1
fi

printf 'crew: roster.conf is valid (%s roles, %s skill reference(s), %s stack note(s)).\n' \
  "$(count_words "$roles")" "$skill_count" "$(count_words "$stack_notes")"
