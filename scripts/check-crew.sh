#!/usr/bin/env bash
# Validate a host's roster.conf and skills.conf against the crew folder and the
# overlay. Schema, keys and every message this script can print:
# docs/crew-config.md.
#
# Exit status: 0 the config is valid; 1 at least one problem, each naming the
# file and the offending line; 3 no roster.conf at all (or no skills.conf for
# --print skills), which verify.sh counts as skipped and never as a pass;
# 2 PROJECT_ROOT is not a directory.
#
# usage: scripts/check-crew.sh [--print <key>]
#
#   --print KEY    print one effective value (crew_dir, overlay_dir, layout,
#                  roles, skills, stack_notes, max_attempts, max_turns,
#                  product_paths, require_task_trailer, review_by_risk,
#                  high_risk_paths, max_workers, delegate.<role>) and exit 0,
#                  or exit 3 with no config. Other scripts read the config
#                  this way instead of growing their own parser; an unknown key
#                  is exit 2.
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
conf_name="roster.conf"

# bad <line> <problem> [raw line] -- a problem tied to a parsed line.
# With --print the file is read quietly: the caller wants one value, and the
# `crew` check is what reports problems with the file as a whole.
bad() {
  [ "$print_mode" -eq 0 ] || return 0
  fail=$((fail + 1))
  printf '  FAIL: %s:%s: %s' "$conf_name" "$1" "$2"
  [ -n "${3:-}" ] && printf ' -- %s' "$3"
  printf '\n'
}

# problem <text> -- a problem with the file as a whole (a missing key, say).
problem() {
  [ "$print_mode" -eq 0 ] || return 0
  fail=$((fail + 1))
  printf '  FAIL: %s: %s\n' "$conf_name" "$1"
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
product_paths=""
require_task_trailer=""
small_diff_limit=""
review_by_risk=""
high_risk_paths=""
max_workers=""
delegate_builder=""
delegate_scout=""
delegate_gauntlet=""
delegate_inspector=""
delegate_sentinel=""
delegate_entries=""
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
skills_config="$PROJECT_ROOT/skills.conf"
skills_entries=""
skills_enabled=""
skills_missing=0
seen_skills=" "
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
    crew_dir | overlay_dir | roles | stack_notes | max_attempts | max_turns | layout) ;;
    product_paths | require_task_trailer | small_diff_limit) ;;
    review_by_risk | high_risk_paths | max_workers) ;;
    delegate.*) ;;
    model.all | model.*) ;;
    skills.all | skills.*)
      bad "$lineno" "skills are enabled in skills.conf, not roster.conf" "$raw"
      continue
      ;;
    *)
      bad "$lineno" "unknown key '$key'" "$raw"
      continue
      ;;
  esac

  case "$key" in
    crew_dir | overlay_dir | max_attempts | max_turns | require_task_trailer | small_diff_limit | review_by_risk | max_workers | delegate.*)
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
    product_paths)
      product_paths="$value"
      ;;
    require_task_trailer)
      require_task_trailer="$value"
      ;;
    small_diff_limit)
      small_diff_limit="$value"
      ;;
    review_by_risk)
      review_by_risk="$value"
      ;;
    high_risk_paths)
      high_risk_paths="$value"
      ;;
    max_workers)
      max_workers="$value"
      ;;
    delegate.*)
      role="${key#delegate.}"
      delegate_entries="${delegate_entries}${role}"$'\x1f'"${lineno}"$'\x1f'"${value}"$'\x1f'"${raw}"$'\n'
      case "$role" in
        builder) delegate_builder="$value" ;;
        scout) delegate_scout="$value" ;;
        gauntlet) delegate_gauntlet="$value" ;;
        inspector) delegate_inspector="$value" ;;
        sentinel) delegate_sentinel="$value" ;;
      esac
      ;;
  esac
done <"$config"

# skills.conf: one <skill>=on|off per line, separate from the roster so a host
# can toggle available skills without editing role wiring. -------------------
if [ ! -f "$skills_config" ]; then
  skills_missing=1
else
  conf_name="skills.conf"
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
      '' | *[!a-z0-9-]*)
        bad "$lineno" "malformed skill name '$key'" "$raw"
        continue
        ;;
    esac

    case " $seen_skills " in
      *" $key "*)
        bad "$lineno" "duplicate skill '$key'" "$raw"
        continue
        ;;
    esac
    seen_skills="$seen_skills$key "

    case "$value" in
      on | off) ;;
      '')
        bad "$lineno" "$key needs on or off" "$raw"
        continue
        ;;
      *)
        bad "$lineno" "$key must be on or off, got '$value'" "$raw"
        continue
        ;;
    esac

    if [ "$value" = "on" ]; then
      skills_enabled="${skills_enabled:+$skills_enabled }$key"
    fi
    skills_entries="${skills_entries}${key}"$'\x1f'"${value}"$'\x1f'"${lineno}"$'\x1f'"${raw}"$'\n'
  done <"$skills_config"
  conf_name="roster.conf"
fi

# --print <key>: one effective value, so no caller grows a second parser. ------
if [ "$print_mode" -eq 1 ]; then
  case "$print_key" in
    crew_dir) printf '%s\n' "$crew_dir" ;;
    overlay_dir) printf '%s\n' "$overlay_dir" ;;
    layout) printf '%s\n' "$layout" ;;
    roles) printf '%s\n' "$roles" ;;
    skills)
      if [ "$skills_missing" -eq 1 ]; then
        printf 'no skills.conf at %s\n' "$skills_config" >&2
        exit 3
      fi
      printf '%s\n' "$skills_enabled"
      ;;
    stack_notes) printf '%s\n' "$stack_notes" ;;
    max_attempts) printf '%s\n' "$max_attempts" ;;
    max_turns) printf '%s\n' "$max_turns" ;;
    product_paths) printf '%s\n' "$product_paths" ;;
    require_task_trailer) printf '%s\n' "${require_task_trailer:-warn}" ;;
    small_diff_limit) printf '%s\n' "${small_diff_limit:-200}" ;;
    review_by_risk) printf '%s\n' "${review_by_risk:-off}" ;;
    high_risk_paths) printf '%s\n' "$high_risk_paths" ;;
    max_workers) printf '%s\n' "${max_workers:-3}" ;;
    delegate.*)
      role="${print_key#delegate.}"
      case "$role" in
        builder) printf '%s\n' "${delegate_builder:-off}" ;;
        scout) printf '%s\n' "${delegate_scout:-off}" ;;
        gauntlet) printf '%s\n' "${delegate_gauntlet:-off}" ;;
        inspector) printf '%s\n' "${delegate_inspector:-off}" ;;
        sentinel) printf '%s\n' "${delegate_sentinel:-off}" ;;
        *)
          printf 'error: --print takes a known key, got %s\n' "$print_key" >&2
          exit 2
          ;;
      esac
      ;;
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
if [ "$skills_missing" -eq 1 ]; then
  conf_name="skills.conf"
  problem "no skills.conf at $skills_config (required next to roster.conf; schema: docs/crew-config.md)"
  conf_name="roster.conf"
fi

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

# Skills: existence, header, and enabled owner roles ------------------------
conf_name="skills.conf"
if [ "$crew_present" -eq 1 ] && [ -n "$skills_entries" ]; then
  while IFS=$'\x1f' read -r skill_name skill_value skill_line skill_raw; do
    [ -n "$skill_name" ] || continue
    skill_file=""
    # Skills live in tiers: core/, roles/ and domains/ under agents/skills/.
    # A legacy flat agents/skills/<skill>.md is still accepted for existing
    # hosts; the overlay wins over the crew folder in either layout.
    for tier in core roles domains; do
      if [ -f "$PROJECT_ROOT/$overlay_dir/agents/skills/$tier/$skill_name.md" ]; then
        skill_file="$PROJECT_ROOT/$overlay_dir/agents/skills/$tier/$skill_name.md"
        break
      fi
    done
    if [ -z "$skill_file" ] && [ -f "$PROJECT_ROOT/$overlay_dir/agents/skills/$skill_name.md" ]; then
      skill_file="$PROJECT_ROOT/$overlay_dir/agents/skills/$skill_name.md"
    fi
    if [ -z "$skill_file" ]; then
      for tier in core roles domains; do
        if [ -f "$crew_root/agents/skills/$tier/$skill_name.md" ]; then
          skill_file="$crew_root/agents/skills/$tier/$skill_name.md"
          break
        fi
      done
    fi
    if [ -z "$skill_file" ] && [ -f "$crew_root/agents/skills/$skill_name.md" ]; then
      skill_file="$crew_root/agents/skills/$skill_name.md"
    fi
    if [ -z "$skill_file" ]; then
      bad "$skill_line" "skill '$skill_name' has no agents/skills/<tier>/$skill_name.md, no flat file and no overlay file" "$skill_raw"
      continue
    fi

    block="$(sed -n '/<!-- crew-skill/,/-->/p' "$skill_file")"
    if [ -z "$block" ]; then
      bad "$skill_line" "skill '$skill_name' has no <!-- crew-skill --> header" "$skill_raw"
      continue
    fi
    owner="$(printf '%s\n' "$block" |
      sed -n 's/^[[:space:]]*owner[[:space:]]*:[[:space:]]*//p' | sed -n '1p')"
    stacks="$(printf '%s\n' "$block" |
      sed -n 's/^[[:space:]]*stacks[[:space:]]*:[[:space:]]*//p' | sed -n '1p')"
    if [ -z "$owner" ]; then
      bad "$skill_line" "skill '$skill_name' has no owner: line in its header" "$skill_raw"
      continue
    fi
    case "$owner" in
      *[!a-z0-9\ -]*)
        bad "$skill_line" "skill '$skill_name' declares a malformed owner: '$owner'" "$skill_raw"
        continue
        ;;
    esac
    if [ -z "$stacks" ]; then
      bad "$skill_line" "skill '$skill_name' has no stacks: line in its header" "$skill_raw"
      continue
    fi
  done <<<"$skills_entries"
fi
conf_name="roster.conf"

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

if [ -n "$require_task_trailer" ]; then
  case "$require_task_trailer" in
    warn | on | off) ;;
    *)
      bad "$lineno" "require_task_trailer must be warn, on or off, got '$require_task_trailer'" "$raw"
      ;;
  esac
fi
if [ -n "$small_diff_limit" ]; then
  case "$small_diff_limit" in
    '' | *[!0-9]* | 0)
      bad "$lineno" "small_diff_limit must be a positive number, got '$small_diff_limit'" "$raw"
      ;;
  esac
fi
if [ -n "$review_by_risk" ]; then
  case "$review_by_risk" in
    on | off) ;;
    *)
      bad "$lineno" "review_by_risk must be on or off, got '$review_by_risk'" "$raw"
      ;;
  esac
fi
if [ -n "$max_workers" ]; then
  case "$max_workers" in
    '' | *[!0-9]* | 0)
      bad "$lineno" "max_workers must be a positive number (ceiling 3), got '$max_workers'" "$raw"
      ;;
    *)
      if [ "$max_workers" -gt 3 ]; then
        bad "$lineno" "max_workers $max_workers exceeds the guardrail ceiling of 3" "$raw"
      fi
      ;;
  esac
fi
if [ -n "$delegate_entries" ]; then
  while IFS=$'\x1f' read -r role dline dvalue draw; do
    [ -n "$role" ] || continue
    case "$role" in
      builder | scout | gauntlet | inspector | sentinel) ;;
      *)
        bad "$dline" "delegate.$role is not allowed: only builder, scout, gauntlet, inspector and sentinel may delegate" "$draw"
        continue
        ;;
    esac
    case "$dvalue" in
      on | off) ;;
      *) bad "$dline" "delegate.$role must be on or off, got '$dvalue'" "$draw" ;;
    esac
  done <<<"$delegate_entries"
fi

if [ "$fail" -ne 0 ]; then
  printf 'crew: %d problem(s) in roster.conf and skills.conf.\n' "$fail"
  exit 1
fi

printf 'crew: roster.conf is valid (%s roles, %s enabled skill(s), %s stack note(s)); skills.conf is valid.\n' \
  "$(count_words "$roles")" "$(count_words "$skills_enabled")" "$(count_words "$stack_notes")"
