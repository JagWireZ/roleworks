#!/usr/bin/env bash
# Closeout validator: a task with activity beyond its brief is complete only
# when the Captain's closing row in assembly.md and report.md agree, no handoff
# is pending, and any requested export matches the report.
#
# usage: scripts/check-closeout.sh [task]
#
# No argument scans .crew/tasks/*/brief.md. One argument checks that task folder.
#
# What it enforces, per task:
#   1. A brief with activity beyond brief.md (build, test, review, acceptance,
#      sentinel report, or handoffs/) or a HEAD that moved from the brief's
#      Baseline commit needs a Captain closing row.
#   2. A closing row needs report.md with Outcome, Final commit, Delivered,
#      Verified, Open evidence/Not proven, Baseline and scope, Contributors and
#      Pending handoffs fields.
#   3. The closing outcome agrees with review.md: ACCEPTED needs Verdict: PASS;
#      CHANGES REQUESTED needs a later Builder row or a next-pass handoff;
#      BLOCKED needs a named human decision.
#   4. Verified rows use Passed, Failed or Skipped; Passed rows carry command /
#      exit evidence and Skipped rows carry a reason.
#   5. Any handoffs/*.md with Status: pending fails, and handoff files carry the
#      required fields. Cleared handoffs stay for audit.
#   6. When docs/reports/ exists, docs/reports/<task>.md must exist and match
#      report.md (the export is requested by creating docs/reports/).
#
# Exit status: 0 tasks are valid or only open briefs are present; 1 at least one
# problem, each naming the task; 3 skipped: no .crew/tasks scratch (a clean clone
# or CI checkout cannot prove closeout because .crew/ is git-ignored); 2 usage.
set -uo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd -P)" || exit 1
# In a host, the direct command `bash <crew_dir>/scripts/check-closeout.sh` runs
# from the host root; resolve that root instead of the vendored crew folder.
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
  printf 'Checks Captain closeout: assembly closing row, report.md, handoffs and export.\n'
}

case "$#" in
  0) task_arg="" ;;
  1)
    case "$1" in
      -h | --help)
        usage
        exit 0
        ;;
      *) task_arg="$1" ;;
    esac
    ;;
  *)
    usage >&2
    exit 2
    ;;
esac

trim() {
  local v="$1"
  v="${v#"${v%%[![:space:]]*}"}"
  v="${v%"${v##*[![:space:]]}"}"
  printf '%s' "$v"
}

fail=0
closed=0
open_count=0

fail_task() {
  local task="$1" message="$2"
  fail=$((fail + 1))
  printf '  FAIL: %s: %s\n' "$task" "$message"
}

check_task() {
  local dir="$1" task brief assembly report closing_row closing_outcome
  local has_activity=0 baseline head_sha baseline_sha line cell
  task="$(basename -- "$dir")"
  brief="$dir/brief.md"
  assembly="$dir/assembly.md"
  report="$dir/report.md"

  closing_row=""
  closing_outcome=""
  if [ -f "$assembly" ]; then
    while IFS= read -r line || [ -n "$line" ]; do
      case "$line" in
        *'|'*) ;;
        *) continue ;;
      esac
      IFS='|' read -r -a cells <<< "$line"
      cell="$(trim "${cells[1]:-}")"
      [ "$cell" = "Captain" ] || continue
      if printf '%s' "$line" | grep -qE '(ACCEPTED|CHANGES REQUESTED|BLOCKED)'; then
        closing_row="$line"
        if printf '%s' "$line" | grep -qE 'CHANGES REQUESTED'; then
          closing_outcome="CHANGES REQUESTED"
        elif printf '%s' "$line" | grep -qE 'ACCEPTED'; then
          closing_outcome="ACCEPTED"
        else
          closing_outcome="BLOCKED"
        fi
      fi
    done <"$assembly"
  fi

  for artifact in build-report.md handoff.md test-report.md review.md acceptance-report.md sentinel-report.md; do
    [ -f "$dir/$artifact" ] && has_activity=1
  done
  if [ -d "$dir/handoffs" ]; then
    for handoff in "$dir"/handoffs/*.md; do
      [ -f "$handoff" ] && has_activity=1
    done
  fi
  baseline="$(sed -n 's/^[[:space:]]*[-*]*[[:space:]]*Baseline:[[:space:]]*commit[[:space:]]*`\([^`]*\)`.*/\1/p' "$brief" | sed -n '1p')"
  if [ -n "$baseline" ]; then
    head_sha="$(git rev-parse HEAD 2>/dev/null || true)"
    baseline_sha="$(git rev-parse --verify --quiet "${baseline}^{commit}" 2>/dev/null || true)"
    if [ -n "$head_sha" ] && [ -n "$baseline_sha" ] && [ "$head_sha" != "$baseline_sha" ]; then
      has_activity=1
    fi
  fi

  if [ -z "$closing_row" ]; then
    if [ "$has_activity" -eq 1 ]; then
      fail_task "$task" 'task has activity beyond the brief but no Captain closing row in assembly.md'
    else
      open_count=$((open_count + 1))
      printf 'closeout: %s is an open brief with no activity yet (not closed)\n' "$task"
    fi
    return 0
  fi

  # 2. Report presence and required fields ----------------------------------
  if [ ! -f "$report" ]; then
    fail_task "$task" 'Captain closing row exists but report.md is missing'
  else
    local report_outcome="" value
    if ! grep -qE '^[[:space:]]*Outcome:[[:space:]]*(ACCEPTED|CHANGES REQUESTED|BLOCKED)[[:space:]]*$' "$report"; then
      fail_task "$task" 'report.md is missing a valid Outcome: ACCEPTED, CHANGES REQUESTED or BLOCKED'
    else
      report_outcome="$(sed -n 's/^[[:space:]]*Outcome:[[:space:]]*//p' "$report" | sed -n '1p' | sed 's/[[:space:]]*$//')"
    fi
    if ! grep -qE '^[[:space:]]*Final commit:[[:space:]]*`?[0-9a-fA-F]{4,40}`?[[:space:]]*$' "$report"; then
      fail_task "$task" 'report.md is missing Final commit: <sha>'
    fi
    if ! grep -qE '^[[:space:]]*(#+[[:space:]]*)?Delivered(:|[[:space:]]|$)' "$report"; then
      fail_task "$task" 'report.md is missing the Delivered section'
    fi
    if ! grep -qE '^[[:space:]]*(#+[[:space:]]*)?Verified(:|[[:space:]]|$)' "$report"; then
      fail_task "$task" 'report.md is missing the Verified section'
    fi
    if ! grep -qE '^[[:space:]]*(#+[[:space:]]*)?(Open evidence|Not proven)(:|[[:space:]]|$)' "$report"; then
      fail_task "$task" 'report.md is missing Open evidence / Not proven'
    fi
    if ! grep -qE '^[[:space:]]*(#+[[:space:]]*)?Baseline and scope(:|[[:space:]]|$)' "$report"; then
      fail_task "$task" 'report.md is missing Baseline and scope'
    fi
    if ! grep -qE '^[[:space:]]*(#+[[:space:]]*)?Contributors(:|[[:space:]]|$)' "$report"; then
      fail_task "$task" 'report.md is missing Contributors'
    else
      local in_contributors=0 found_contributor=0
      while IFS= read -r line || [ -n "$line" ]; do
        if printf '%s' "$line" | grep -qE '^[[:space:]]*(#+[[:space:]]*)?Contributors(:|[[:space:]]|$)'; then
          in_contributors=1
          continue
        fi
        if [ "$in_contributors" -eq 1 ]; then
          if printf '%s' "$line" | grep -qE '^[[:space:]]*#'; then
            break
          fi
          if printf '%s' "$line" | grep -qE '^[[:space:]]*[-*][[:space:]]+[^[:space:]]'; then
            found_contributor=1
            break
          fi
        fi
      done <"$report"
      if [ "$found_contributor" -eq 0 ]; then
        fail_task "$task" 'report.md Contributors has no role line'
      fi
    fi
    if ! grep -qE '^[[:space:]]*Pending handoffs:[[:space:]]*' "$report"; then
      fail_task "$task" 'report.md is missing Pending handoffs:'
    else
      value="$(sed -n 's/^[[:space:]]*Pending handoffs:[[:space:]]*//p' "$report" | sed -n '1p' | sed 's/[[:space:]]*$//')"
      if [ "$(printf '%s' "$value" | tr '[:upper:]' '[:lower:]')" != "none" ]; then
        fail_task "$task" 'report.md Pending handoffs must be none at closeout'
      fi
    fi

    # Verified table --------------------------------------------------------
    local in_verified=0 verified_rows=0 header_seen=0 status evidence
    while IFS= read -r line || [ -n "$line" ]; do
      if [ "$in_verified" -eq 0 ]; then
        if printf '%s' "$line" | grep -qE '^[[:space:]]*(#+[[:space:]]*)?Verified(:|[[:space:]]|$)'; then
          in_verified=1
        fi
        continue
      fi
      if printf '%s' "$line" | grep -qE '^[[:space:]]*#'; then
        break
      fi
      case "$line" in
        *'|'*) ;;
        *) continue ;;
      esac
      case "$line" in
        *---*) continue ;;
      esac
      if [ "$header_seen" -eq 0 ] && printf '%s' "$line" | grep -qE 'Check.*Status'; then
        header_seen=1
        continue
      fi
      IFS='|' read -r -a cells <<< "$line"
      status="$(trim "${cells[2]:-}")"
      evidence="$(trim "${cells[3]:-}")"
      verified_rows=$((verified_rows + 1))
      case "$status" in
        Passed | Failed | Skipped) ;;
        *)
          fail_task "$task" "Verified row uses invalid status '$status' (use Passed, Failed or Skipped)"
          ;;
      esac
      if [ "$status" = "Passed" ] && ! printf '%s' "$evidence" | grep -qiE '(exit[[:space:]]*=?[[:space:]]*[0-9]|exit[[:space:]]+[0-9]|exit status:[[:space:]]*[0-9])'; then
        fail_task "$task" "Passed row has no command/exit evidence: $evidence"
      fi
      if [ "$status" = "Skipped" ] && { [ -z "$evidence" ] || [ "$evidence" = "-" ]; }; then
        fail_task "$task" 'Skipped row has no reason in Evidence'
      fi
    done <"$report"
    if [ "$verified_rows" -eq 0 ]; then
      fail_task "$task" 'report.md Verified table has no rows'
    fi

    # 3. Outcome agreement --------------------------------------------------
    if [ -n "$report_outcome" ] && [ "$report_outcome" != "$closing_outcome" ]; then
      fail_task "$task" "report Outcome '$report_outcome' disagrees with closing row '$closing_outcome'"
    fi
    case "$closing_outcome" in
      ACCEPTED)
        if [ ! -f "$dir/review.md" ] ||
          ! grep -qiE '^[[:space:]]*Verdict:[[:space:]]*PASS[[:space:]]*$' "$dir/review.md"; then
          fail_task "$task" 'ACCEPTED requires review.md with Verdict: PASS'
        fi
        ;;
      "CHANGES REQUESTED")
        local next_pass=0 assembly_line=0 closing_line=0 row_role
        if [ -f "$assembly" ]; then
          while IFS= read -r line || [ -n "$line" ]; do
            assembly_line=$((assembly_line + 1))
            [ "$line" = "$closing_row" ] && closing_line="$assembly_line"
            case "$line" in
              *'|'*) ;;
              *) continue ;;
            esac
            IFS='|' read -r -a cells <<< "$line"
            row_role="$(trim "${cells[1]:-}")"
            if [ "$row_role" = "Builder" ] && [ "$closing_line" -gt 0 ] && [ "$assembly_line" -gt "$closing_line" ]; then
              next_pass=1
            fi
          done <"$assembly"
        fi
        if [ "$next_pass" -eq 0 ] && [ -d "$dir/handoffs" ]; then
          for handoff in "$dir"/handoffs/*.md; do
            [ -f "$handoff" ] || continue
            if grep -qiE '^[[:space:]]*Next role:[[:space:]]*builder[[:space:]]*$' "$handoff"; then
              next_pass=1
            fi
          done
        fi
        if [ "$next_pass" -eq 0 ]; then
          fail_task "$task" 'CHANGES REQUESTED needs a subsequent Builder row or next-pass handoff'
        fi
        ;;
      BLOCKED)
        if ! grep -qE '^[[:space:]]*Human decision:[[:space:]]*[^<[:space:]].*' "$report"; then
          fail_task "$task" 'BLOCKED must name the human decision (Human decision: <question>)'
        fi
        ;;
    esac
  fi

  # 5. Handoffs -------------------------------------------------------------
  if [ -d "$dir/handoffs" ]; then
    local handoff status
    for handoff in "$dir"/handoffs/*.md; do
      [ -f "$handoff" ] || continue
      for field in 'Status:' 'Next role:' 'Task:' 'Inputs:' 'Artifact to write:' 'Command:'; do
        grep -qE "^[[:space:]]*${field}" "$handoff" ||
          fail_task "$task" "handoff $(basename -- "$handoff") is missing $field"
      done
      grep -qE '^##[[:space:]]+Prompt[[:space:]]*$' "$handoff" ||
        fail_task "$task" "handoff $(basename -- "$handoff") is missing the ## Prompt block"
      status="$(sed -n 's/^[[:space:]]*Status:[[:space:]]*//p' "$handoff" | sed -n '1p' | sed 's/[[:space:]]*$//')"
      case "$status" in
        pending)
          fail_task "$task" "handoff $(basename -- "$handoff") is still pending"
          ;;
        cleared)
          grep -qE '^[[:space:]]*Cleared:[[:space:]]*[^[:space:]]' "$handoff" ||
            fail_task "$task" "cleared handoff $(basename -- "$handoff") is missing Cleared:"
          ;;
        *)
          fail_task "$task" "handoff $(basename -- "$handoff") has invalid Status '$status' (use pending or cleared)"
          ;;
      esac
    done
  fi

  # 6. Export ---------------------------------------------------------------
  if [ -d "$PROJECT_ROOT/docs/reports" ] && [ -f "$report" ]; then
    local export="$PROJECT_ROOT/docs/reports/$task.md"
    if [ ! -f "$export" ]; then
      fail_task "$task" "docs/reports/$task.md is missing (run scripts/export-report.sh $task)"
    elif ! cmp -s "$report" "$export"; then
      fail_task "$task" "docs/reports/$task.md differs from report.md (re-run scripts/export-report.sh $task)"
    fi
  fi

  closed=$((closed + 1))
  return 0
}

tasks=()
if [ -n "$task_arg" ]; then
  if [ ! -d "$PROJECT_ROOT/.crew/tasks" ]; then
    printf 'closeout: skipped (no .crew/tasks scratch; closeout is enforced locally when task scratch exists, not provable from a clone because .crew/ is git-ignored).\n'
    exit 3
  fi
  if [ ! -f "$PROJECT_ROOT/.crew/tasks/$task_arg/brief.md" ]; then
    printf 'closeout: no brief at .crew/tasks/%s/brief.md\n' "$task_arg" >&2
    exit 1
  fi
  tasks+=("$PROJECT_ROOT/.crew/tasks/$task_arg")
else
  if [ ! -d "$PROJECT_ROOT/.crew/tasks" ]; then
    printf 'closeout: skipped (no .crew/tasks scratch; closeout is enforced locally when task scratch exists, not provable from a clone because .crew/ is git-ignored).\n'
    exit 3
  fi
  for brief in "$PROJECT_ROOT"/.crew/tasks/*/brief.md; do
    [ -f "$brief" ] || continue
    tasks+=("$(dirname -- "$brief")")
  done
  if [ "${#tasks[@]}" -eq 0 ]; then
    printf 'closeout: skipped (no task brief under .crew/tasks; closeout is enforced locally when task scratch exists, not provable from a clone because .crew/ is git-ignored).\n'
    exit 3
  fi
fi

for dir in "${tasks[@]}"; do
  check_task "$dir"
done

if [ "$fail" -ne 0 ]; then
  printf 'closeout: %d problem(s).\n' "$fail"
  exit 1
fi

printf 'closeout: %d closed task(s), %d open brief(s), no problems.\n' "$closed" "$open_count"
exit 0
