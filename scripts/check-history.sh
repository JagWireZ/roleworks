#!/usr/bin/env bash
# Brief check against commit history: every commit in BASE..HEAD that changes a
# product path must carry a `Crew-Task: <task-id>` trailer (docs/decisions/0004
# and the plan's Workstream 3 design decision).
#
# Product paths come from `SCOPE_PATHS` (per-run override) or `product_paths=` in
# roster.conf, read through check-crew.sh --print. If neither is set the check
# exits 3 with NOT PROVEN rather than guessing a default.
#
# `require_task_trailer=warn|on|off` in roster.conf (default warn):
#   warn  report missing trailers, exit 0 (the first release's behaviour)
#   on    fail on missing trailers
#   off   skip the check (exit 3, NOT PROVEN)
#
# Allow-list: docs-only commits (every changed path is a Markdown file or under
# docs/) and dependency-bot commits (author, committer or subject names
# dependabot, renovate or github-actions).
#
# Squash-merge fallback: PR_TITLE and PR_BODY_FILE (or PR_BODY) are also searched
# for the trailer when a commit lacks it, because a squash merge keeps only the
# PR title and body.
#
# usage: scripts/check-history.sh [--base REF]
#
# Exit status: 0 clean (or warning mode); 1 missing trailer in `on` mode;
# 3 skipped (no product paths, mode off, not a git worktree, no base branch);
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
  printf 'usage: %s [--base REF]\n\n' "$0"
  printf 'Checks commits in BASE..HEAD touching product paths for a Crew-Task: trailer.\n'
}

base="${HISTORY_BASE:-}"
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
    *)
      printf 'error: unknown option: %s\n' "$1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

if ! git -C "$PROJECT_ROOT" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  printf 'history: skipped (not a git worktree; commit history cannot be checked).\n'
  exit 3
fi
if ! git -C "$PROJECT_ROOT" rev-parse --verify -q HEAD >/dev/null 2>&1; then
  printf 'history: skipped (no commits yet; there is no history to check).\n'
  exit 3
fi

product_paths=""
require_mode="warn"
if [ -f "$SCRIPT_DIR/check-crew.sh" ]; then
  if value="$(PROJECT_ROOT="$PROJECT_ROOT" bash "$SCRIPT_DIR/check-crew.sh" --print product_paths 2>/dev/null)"; then
    product_paths="$value"
  fi
  if value="$(PROJECT_ROOT="$PROJECT_ROOT" bash "$SCRIPT_DIR/check-crew.sh" --print require_task_trailer 2>/dev/null)"; then
    [ -n "$value" ] && require_mode="$value"
  fi
fi

case "$require_mode" in
  warn | on | off) ;;
  *) require_mode="warn" ;;
esac
if [ "$require_mode" = "off" ]; then
  printf 'history: skipped (require_task_trailer=off in roster.conf; history is not proven).\n'
  exit 3
fi

effective_paths="${SCOPE_PATHS:-$product_paths}"
if [ -z "${effective_paths//[[:space:]]/}" ]; then
  printf 'NOT PROVEN: history check has no product paths: set product_paths= in roster.conf or SCOPE_PATHS for this run; no default is guessed.\n'
  exit 3
fi
read -r -a allowed <<<"$effective_paths"

if [ -z "$base" ]; then
  if git -C "$PROJECT_ROOT" rev-parse --verify --quiet origin/master >/dev/null 2>&1; then
    base="$(git -C "$PROJECT_ROOT" merge-base HEAD origin/master 2>/dev/null || printf 'origin/master')"
  elif git -C "$PROJECT_ROOT" rev-parse --verify --quiet master >/dev/null 2>&1; then
    base="$(git -C "$PROJECT_ROOT" merge-base HEAD master 2>/dev/null || printf 'master')"
  elif git -C "$PROJECT_ROOT" rev-parse --verify --quiet origin/HEAD >/dev/null 2>&1; then
    branch="$(git -C "$PROJECT_ROOT" rev-parse --abbrev-ref origin/HEAD 2>/dev/null)"
    base="$(git -C "$PROJECT_ROOT" merge-base HEAD "$branch" 2>/dev/null || printf '%s' "$branch")"
  else
    printf 'history: skipped (no origin/master or master to use as a base; pass --base REF or HISTORY_BASE).\n'
    exit 3
  fi
fi
if ! git -C "$PROJECT_ROOT" rev-parse --verify --quiet "$base^{commit}" >/dev/null; then
  printf 'error: base ref "%s" does not exist; pass --base REF or HISTORY_BASE\n' "$base" >&2
  exit 1
fi

pr_text=""
[ -n "${PR_TITLE:-}" ] && pr_text="${pr_text}${PR_TITLE}"$'\n'
if [ -n "${PR_BODY_FILE:-}" ] && [ -f "$PR_BODY_FILE" ]; then
  pr_text="${pr_text}$(cat "$PR_BODY_FILE" 2>/dev/null || true)"$'\n'
fi
[ -n "${PR_BODY:-}" ] && pr_text="${pr_text}${PR_BODY}"$'\n'
pr_has_trailer=0
if printf '%s' "$pr_text" | grep -qE '^[[:space:]]*Crew-Task:[[:space:]]*[^[:space:]]+'; then
  pr_has_trailer=1
fi

is_product_path() {
  local file="$1" pattern
  for pattern in "${allowed[@]}"; do
    # shellcheck disable=SC2053 # unquoted on purpose: these are globs
    if [[ "$file" == "$pattern" || "$file" == "${pattern%/}"/* ]]; then
      return 0
    fi
  done
  return 1
}

# docs-only allow-list: every changed path is Markdown or under docs/.
is_docs_only() {
  local file
  for file in "$@"; do
    case "$file" in
      docs/* | *.md) ;;
      *) return 1 ;;
    esac
  done
  return 0
}

is_bot_commit() {
  local sha="$1" meta
  meta="$(git -C "$PROJECT_ROOT" show -s --format='%an %ae %cn %ce %s' "$sha" 2>/dev/null || true)"
  printf '%s' "$meta" | grep -qiE '(dependabot|renovate|github-actions)(\[bot\])?'
}

fail=0
warn=0
checked=0
missing_commits=""

while IFS= read -r sha; do
  [ -n "$sha" ] || continue
  checked=$((checked + 1))
  files=()
  while IFS= read -r file; do
    [ -n "$file" ] || continue
    files+=("$file")
  done < <(git -C "$PROJECT_ROOT" -c core.quotepath=false diff-tree --no-commit-id --name-only -r "$sha" 2>/dev/null)
  [ "${#files[@]}" -gt 0 ] || continue

  if is_docs_only "${files[@]}"; then
    continue
  fi
  if is_bot_commit "$sha"; then
    continue
  fi

  touches_product=0
  for file in "${files[@]}"; do
    if is_product_path "$file"; then
      touches_product=1
      break
    fi
  done
  [ "$touches_product" -eq 1 ] || continue

  message="$(git -C "$PROJECT_ROOT" log -1 --format=%B "$sha" 2>/dev/null || true)"
  if printf '%s' "$message" | grep -qE '^[[:space:]]*Crew-Task:[[:space:]]*[^[:space:]]+'; then
    continue
  fi
  if [ "$pr_has_trailer" -eq 1 ]; then
    continue
  fi

  short="$(git -C "$PROJECT_ROOT" rev-parse --short "$sha" 2>/dev/null || printf '%s' "$sha")"
  subject="$(git -C "$PROJECT_ROOT" log -1 --format=%s "$sha" 2>/dev/null || true)"
  if [ "$require_mode" = "on" ]; then
    fail=$((fail + 1))
    printf '  FAIL: commit %s touches product paths with no Crew-Task: trailer: %s\n' "$short" "$subject"
    missing_commits="${missing_commits}${missing_commits:+$'\n'}  $short $subject"
  else
    warn=$((warn + 1))
    printf '  WARNING: commit %s touches product paths with no Crew-Task: trailer: %s\n' "$short" "$subject"
  fi
done < <(git -C "$PROJECT_ROOT" rev-list --reverse "$base..HEAD" 2>/dev/null)

if [ "$fail" -ne 0 ]; then
  printf 'history: %d commit(s) in %s..HEAD touch product paths without a Crew-Task: trailer.\n' "$fail" "$base"
  printf 'Add `Crew-Task: <task-id>` as a commit trailer, or squash with the trailer in the PR title/body.\n'
  exit 1
fi
if [ "$warn" -ne 0 ]; then
  printf 'history: WARNING mode (%d commit(s) without a Crew-Task: trailer; set require_task_trailer=on to fail).\n' "$warn"
fi
if [ "$checked" -eq 0 ]; then
  printf 'history: no commits in %s..HEAD.\n' "$base"
else
  printf 'history: %d commit(s) in %s..HEAD checked; product-path commits carry Crew-Task: trailers.\n' "$checked" "$base"
fi
exit 0
