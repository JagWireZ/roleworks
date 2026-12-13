#!/usr/bin/env bash
# Hire the crew into a host project. Run once, after the crew folder is in place.
#
# It writes the host-owned files once and nothing else:
#   roster.conf         the documented default roster
#   scripts/verify.sh  the thin host wrapper
#   AGENTS.md          the host contract when absent; a marked block appended to
#                      an existing AGENTS.md otherwise
# It never overwrites `roster.conf` or `scripts/verify.sh`, never creates the
# optional overlay, never writes inside the crew folder, makes no commit and
# needs no network.
#
# usage: scripts/hire.sh [--dry-run]
#
# Roots: PROJECT_ROOT (the environment variable wins, otherwise the folder that
# contains this crew) is the host being hired into. It must be a git worktree
# root, so running this from the crew repository can never write into its
# parent. The crew is found from this script's folder, so the same file works
# from a submodule, a clone or a plain copy.
set -uo pipefail

usage() {
  printf 'usage: %s [--dry-run]\n\n' "$0"
  printf 'Writes roster.conf, scripts/verify.sh and AGENTS.md into PROJECT_ROOT.\n'
}

dry_run=0
while [ "$#" -gt 0 ]; do
  case "$1" in
    --dry-run) dry_run=1 ;;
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
  shift
done

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd -P)" || exit 1
CREW_ROOT="$(cd -- "$SCRIPT_DIR/.." >/dev/null 2>&1 && pwd -P)" || exit 1
requested_root="${PROJECT_ROOT:-$(dirname -- "$CREW_ROOT")}"
PROJECT_ROOT="$(cd -- "$requested_root" >/dev/null 2>&1 && pwd -P)" || {
  printf 'error: PROJECT_ROOT is not a directory: %s\n' "$requested_root" >&2
  exit 1
}

if [ ! -f "$CREW_ROOT/CREW.md" ]; then
  printf 'error: not a crew checkout: %s has no CREW.md\n' "$CREW_ROOT" >&2
  exit 1
fi
templates="$CREW_ROOT/agents/templates"
for file in "$templates/AGENTS.host.md" "$templates/verify.host.sh"; do
  if [ ! -f "$file" ]; then
    printf 'error: the crew is missing installer input: %s\n' "$file" >&2
    exit 1
  fi
done

top="$(git -C "$PROJECT_ROOT" rev-parse --show-toplevel 2>/dev/null || true)"
if [ "$top" != "$PROJECT_ROOT" ]; then
  printf 'error: PROJECT_ROOT is not a git worktree root: %s\n' "$PROJECT_ROOT" >&2
  printf 'Run this from the host that contains %s/, or set PROJECT_ROOT to it.\n' \
    "$(basename -- "$CREW_ROOT")" >&2
  printf 'A project nested in a larger repository needs its own worktree —\n' >&2
  printf '  git worktree add <path> <branch>\n' >&2
  printf '— or must be hired at the repository root; never from a subdirectory.\n' >&2
  exit 1
fi

crew_name="$(basename -- "$CREW_ROOT")"
project_name="$(basename -- "$PROJECT_ROOT")"
roles="captain builder gauntlet inspector sentinel scribe scout dispatcher"

printf 'hire: crew at %s\n' "$CREW_ROOT"
printf 'hire: host %s\n' "$PROJECT_ROOT"
if [ "$dry_run" -eq 1 ]; then
  printf 'dry run: nothing will be written\n'
fi

# roster.conf ----------------------------------------------------------------
conf="$PROJECT_ROOT/roster.conf"
if [ -e "$conf" ]; then
  printf '  keep    roster.conf (exists; not overwritten)\n'
else
  printf '  write   roster.conf (%s roles)\n' \
    "$(printf '%s\n' $roles | wc -l | tr -d '[:space:]')"
  if [ "$dry_run" -eq 0 ]; then
    {
      cat <<EOF
# roster.conf: the agent team only. No project facts.
# Schema and validation: $crew_name/docs/crew-config.md
crew_dir=$crew_name
overlay_dir=crew-local

roles=$roles

skills.all=handoff
skills.captain=choose-stack
skills.builder=add-feature fix-bug wire-verify
skills.gauntlet=add-test fix-bug
skills.inspector=review-diff
skills.sentinel=audit-dependencies
skills.scribe=record-decision
skills.dispatcher=prepare-release

max_attempts=3
max_turns=40

# Optional model labels: one word per role, a label for the harness, not a
# setting the crew can apply. Uncomment the ones this project records.
# model.all=
EOF
      for role in $roles; do printf '# model.%s=\n' "$role"; done
    } >"$conf"
  fi
fi

# scripts/verify.sh ---------------------------------------------------------
wrapper="$PROJECT_ROOT/scripts/verify.sh"
if [ -e "$wrapper" ]; then
  printf '  keep    scripts/verify.sh (exists; not overwritten)\n'
else
  printf '  write   scripts/verify.sh (host wrapper)\n'
  if [ "$dry_run" -eq 0 ]; then
    mkdir -p "$PROJECT_ROOT/scripts"
    cp "$templates/verify.host.sh" "$wrapper"
    chmod +x "$wrapper"
  fi
fi

# AGENTS.md -----------------------------------------------------------------
agents_md="$PROJECT_ROOT/AGENTS.md"
block() {
  cat <<EOF
<!-- roleworks:begin -->
## Roleworks crew

This project is staffed through the Roleworks crew in \`$crew_name/\`. Read
\`AGENTS.md\` (this file) and \`roster.conf\` for the enabled roles and their
skills, then \`$crew_name/docs/hiring.md\` for what the crew owns versus what this
project owns. Never edit the crew folder: project-specific roles and skills go in
\`crew-local/\` at the crew's relative paths, and are named in \`roster.conf\`.
<!-- roleworks:end -->
EOF
}

if [ ! -e "$agents_md" ]; then
  printf '  write   AGENTS.md (from the crew scaffold, for %s)\n' "$project_name"
  if [ "$dry_run" -eq 0 ]; then
    sed -e "s|roleworks/|$crew_name/|g" -e "s|<project>|$project_name|g" \
      "$templates/AGENTS.host.md" >"$agents_md"
  fi
elif grep -qF 'roleworks:begin' "$agents_md"; then
  printf '  keep    AGENTS.md (already carries the crew block)\n'
else
  printf '  append  AGENTS.md (marked crew block)\n'
  if [ "$dry_run" -eq 0 ]; then
    printf '\n' >>"$agents_md"
    block >>"$agents_md"
  fi
fi

printf '\n'
if [ "$dry_run" -eq 1 ]; then
  printf 'dry run: nothing written.\n'
else
  printf 'hired. Next: review roster.conf, rewrite AGENTS.md for this project, then run\n'
  printf '  bash scripts/verify.sh\n'
fi
