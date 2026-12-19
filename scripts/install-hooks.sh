#!/usr/bin/env bash
# Opt-in: install a pre-commit hook that runs scripts/verify.sh, or a commit-msg
# hook that adds `Crew-Task: <task-id>` only from the single open brief.
# Nothing is installed automatically, and nothing is written outside .git/.
#
# The commit-msg hook never invents a task id and never commits: with no open
# brief, or more than one, it leaves the message untouched.
#
# Roots: PROJECT_ROOT (the environment variable wins, otherwise the parent of
# this script's folder) is the repository whose hook is written. Hook location
# and repo checks run as `git -C "$PROJECT_ROOT"`, so installing from a crew
# folder inside a host writes the host's hook. The pre-commit hook runs the
# verify.sh that ships beside this script, with this PROJECT_ROOT exported.
set -uo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd -P)" || exit 1
requested_root="${PROJECT_ROOT:-$SCRIPT_DIR/..}"
PROJECT_ROOT="$(cd -- "$requested_root" >/dev/null 2>&1 && pwd -P)" || {
  printf 'error: PROJECT_ROOT is not a directory: %s\n' "$requested_root" >&2
  exit 1
}
cd "$PROJECT_ROOT" || exit 1

usage() {
  printf 'usage: %s [--pre-commit | --commit-msg] [--force]\n\n' "$0"
  printf 'Default installs .git/hooks/pre-commit so every commit runs scripts/verify.sh.\n'
  printf '--commit-msg installs .git/hooks/commit-msg, which adds Crew-Task: <id> from\n'
  printf 'the single open brief and never invents an id or commits.\n'
  printf 'Refuses to replace a hook it did not write unless --force is given.\n'
}

force=0
which="pre-commit"
case_count=0
while [ "$#" -gt 0 ]; do
  case "$1" in
    --force)
      force=1
      shift
      ;;
    --pre-commit)
      which="pre-commit"
      case_count=$((case_count + 1))
      shift
      ;;
    --commit-msg)
      which="commit-msg"
      case_count=$((case_count + 1))
      shift
      ;;
    -h | --help)
      usage
      exit 0
      ;;
    *)
      printf 'unknown argument: %s\n' "$1" >&2
      usage >&2
      exit 2
      ;;
  esac
done
if [ "$case_count" -gt 1 ]; then
  printf 'error: choose one of --pre-commit or --commit-msg\n' >&2
  exit 2
fi

if ! git -C "$PROJECT_ROOT" rev-parse --git-dir >/dev/null 2>&1; then
  printf 'not a git repository: run this from a checkout\n' >&2
  exit 1
fi

hooks_dir="$(git -C "$PROJECT_ROOT" rev-parse --git-path hooks)" || exit 1
case "$hooks_dir" in
  /*) ;;
  *) hooks_dir="$PROJECT_ROOT/$hooks_dir" ;;
esac
hook="$hooks_dir/$which"

if [ "$which" = "pre-commit" ]; then
  content="$(cat <<HOOK
#!/usr/bin/env bash
# Installed by scripts/install-hooks.sh.
# Runs the single verify entry point; bypass with git commit --no-verify.
PROJECT_ROOT="$PROJECT_ROOT"
export PROJECT_ROOT
exec bash "$SCRIPT_DIR/verify.sh"
HOOK
)"
else
  content="$(cat <<HOOK
#!/usr/bin/env bash
# Installed by scripts/install-hooks.sh --commit-msg.
# Adds Crew-Task: <task-id> only from the single open brief; never invents an
# id and never commits. Bypass with git commit --no-verify.
msg_file="\${1:-}"
[ -n "\$msg_file" ] && [ -f "\$msg_file" ] || exit 0
PROJECT_ROOT="$PROJECT_ROOT"
export PROJECT_ROOT
grep -qE '^[[:space:]]*Crew-Task:' "\$msg_file" && exit 0
open=""
count=0
for brief in "\$PROJECT_ROOT"/.crew/tasks/*/brief.md; do
  [ -f "\$brief" ] || continue
  log="\$(dirname -- "\$brief")/assembly.md"
  if [ -f "\$log" ] && grep -qE '^[[:space:]]*\\|[[:space:]]*Captain[[:space:]]*\\|.*(ACCEPTED|CHANGES REQUESTED|BLOCKED)' "\$log"; then
    continue
  fi
  open="\$(basename -- "\$(dirname -- "\$brief")")"
  count=\$((count + 1))
done
if [ "\$count" -eq 1 ] && [ -n "\$open" ]; then
  printf '\\nCrew-Task: %s\\n' "\$open" >>"\$msg_file"
  printf 'commit-msg: added Crew-Task: %s from the open brief\\n' "\$open"
fi
exit 0
HOOK
)"
fi

if [ -f "$hook" ] && [ "$force" -ne 1 ]; then
  if diff -q <(printf '%s\n' "$content") "$hook" >/dev/null 2>&1; then
    printf '%s hook already installed: %s\n' "$which" "$hook"
    exit 0
  fi
  printf 'refusing to overwrite an existing hook: %s\n' "$hook" >&2
  printf 're-run with --force to replace it.\n' >&2
  exit 1
fi

mkdir -p "$hooks_dir" || exit 1
printf '%s\n' "$content" >"$hook" || exit 1
chmod +x "$hook" || exit 1

printf 'installed %s hook: %s\n' "$which" "$hook"
if [ "$which" = "pre-commit" ]; then
  printf 'it runs: bash %s\n' "$SCRIPT_DIR/verify.sh"
else
  printf 'it adds Crew-Task from the single open brief; never invents an id or commits\n'
fi
