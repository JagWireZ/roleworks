#!/usr/bin/env bash
# Hire the crew into a host project. Run once, after the crew folder is in place.
#
# It writes the host-owned files once and nothing else:
#   roster.conf         the documented default roster
#   skills.conf         the default skill toggles (on/off per available skill)
#   .gitignore         one marked block that ignores task scratch
#   scripts/verify.sh  the thin host wrapper
#   AGENTS.md          the host contract when absent; a marked block appended to
#                      an existing AGENTS.md otherwise
#
# With `--with-ci github|gitlab` it additionally writes one CI adapter file
# (`.github/workflows/verify.yml` or `.gitlab-ci.yml`) from
# `agents/templates/ci/`. Without the flag it writes nothing CI-related and
# prints the manual copy step instead. An existing identical CI file is kept
# (exit 0); an existing different file is refused before anything is written.
# It never overwrites `roster.conf`, `skills.conf`, `scripts/verify.sh` or a
# different CI file, never creates the optional overlay, never writes inside the
# crew folder, makes no commit and needs no network.
#
# It refuses a root it cannot hire correctly, instead of writing a half install:
# a folder that is not a git worktree root, a crew folder that is not a direct
# child of it, and an existing `scripts/verify.sh` it did not write. Every write
# is checked, so a file it could not write stops the run with exit 1. At the end
# it runs the crew's `check-crew.sh` when the crew ships it, so a roster this
# crew cannot accept fails here, not in the first gate run.
#
# usage: scripts/hire.sh [--dry-run] [--crew full|minimal] [--product-paths "PATHS"] [--with-ci github|gitlab]
#
# Roots: PROJECT_ROOT (the environment variable wins, otherwise the folder that
# contains this crew) is the host being hired into. It must be a git worktree
# root, so running this from the crew repository can never write into its
# parent. The crew is found from this script's folder, so the same file works
# from a submodule, a clone or a plain copy.
set -uo pipefail

usage() {
  printf 'usage: %s [--dry-run] [--crew full|minimal] [--product-paths "PATHS"] [--with-ci github|gitlab]\n\n' "$0"
  printf 'Writes roster.conf, skills.conf, .gitignore, scripts/verify.sh and AGENTS.md into PROJECT_ROOT.\n'
  printf 'With --crew minimal, writes roles=captain builder inspector (never the default).\n'
  printf 'With --product-paths, writes product_paths= in roster.conf (no guessed default).\n'
  printf 'With --with-ci, also writes one CI adapter file from agents/templates/ci/.\n'
}

dry_run=0
crew_kind="full"
product_paths_arg=""
with_ci=""
while [ "$#" -gt 0 ]; do
  case "$1" in
    --dry-run)
      dry_run=1
      shift
      ;;
    --crew)
      [ "$#" -ge 2 ] || { printf 'error: --crew needs full or minimal\n' >&2; exit 2; }
      crew_kind="$2"
      shift 2
      ;;
    --crew=*)
      crew_kind="${1#--crew=}"
      shift
      ;;
    --product-paths)
      [ "$#" -ge 2 ] || { printf 'error: --product-paths needs a list of paths\n' >&2; exit 2; }
      product_paths_arg="$2"
      shift 2
      ;;
    --product-paths=*)
      product_paths_arg="${1#--product-paths=}"
      shift
      ;;
    --with-ci)
      [ "$#" -ge 2 ] || { printf 'error: --with-ci needs github or gitlab\n' >&2; exit 2; }
      with_ci="$2"
      shift 2
      ;;
    --with-ci=*)
      with_ci="${1#--with-ci=}"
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
case "$with_ci" in
  "" | github | gitlab) ;;
  *)
    printf 'error: --with-ci must be github or gitlab, got %s\n' "$with_ci" >&2
    exit 2
    ;;
esac
case "$crew_kind" in
  full | minimal) ;;
  *)
    printf 'error: --crew must be full or minimal, got %s\n' "$crew_kind" >&2
    exit 2
    ;;
esac
if [ -n "$product_paths_arg" ]; then
  for word in $product_paths_arg; do
    case "$word" in
      *://* | /* | *..*)
        printf 'error: --product-paths entries must be relative paths or globs, got %s\n' "$word" >&2
        exit 2
        ;;
    esac
  done
fi

# require_written <file> -- a write that produced nothing is a failed hire, not a
# quiet success. Every write below ends with this.
require_written() {
  [ -s "$1" ] && return 0
  printf 'error: could not write %s\n' "$1" >&2
  printf 'Check the permissions of %s and run this again.\n' "$(dirname -- "$1")" >&2
  exit 1
}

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
for file in "$templates/AGENTS.host.md" "$templates/skills.host.conf" "$templates/verify.host.sh"; do
  if [ ! -f "$file" ]; then
    printf 'error: the crew is missing installer input: %s\n' "$file" >&2
    exit 1
  fi
done

# --with-ci is the only path that touches a CI provider path. Resolve the
# target and its preflight refusal here, before any write, so a refused run
# leaves the host untouched.
ci_source=""
ci_target=""
ci_action="none"
case "$with_ci" in
  github)
    ci_source="$templates/ci/verify.github.yml"
    ci_target="$PROJECT_ROOT/.github/workflows/verify.yml"
    ;;
  gitlab)
    ci_source="$templates/ci/verify.gitlab-ci.yml"
    ci_target="$PROJECT_ROOT/.gitlab-ci.yml"
    ;;
esac
if [ -n "$ci_source" ]; then
  if [ ! -f "$ci_source" ]; then
    printf 'error: the crew is missing installer input: %s\n' "$ci_source" >&2
    exit 1
  fi
  if [ -e "$ci_target" ]; then
    if cmp -s "$ci_source" "$ci_target"; then
      ci_action=keep
    else
      printf 'error: CI file exists and differs from the template: %s\n' "$ci_target" >&2
      printf 'Refusing to overwrite it. Move it aside, merge the changes by hand,\n' >&2
      printf 'or leave it alone and run without --with-ci. Nothing was written.\n' >&2
      exit 1
    fi
  else
    ci_action=write
  fi
fi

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
if [ "$crew_kind" = "minimal" ]; then
  roles="captain builder inspector"
else
  roles="captain builder gauntlet inspector sentinel scribe scout dispatcher"
fi

# The wrapper finds the crew as <project>/<crew folder>. A crew somewhere else in
# the tree installs files that cannot run, so refuse before writing any.
if [ "$(dirname -- "$CREW_ROOT")" != "$PROJECT_ROOT" ]; then
  printf 'error: the crew folder is not a direct child of PROJECT_ROOT: %s\n' "$CREW_ROOT" >&2
  printf 'The host wrapper looks for %s/%s/, so the crew must sit there.\n' \
    "$PROJECT_ROOT" "$crew_name" >&2
  printf 'Move the crew to that path, or set PROJECT_ROOT to the folder that contains it.\n' >&2
  exit 1
fi

# An existing `scripts/verify.sh` this installer did not write hides the crew's
# checks behind the host's own script: the hire would look successful and prove
# nothing. Refuse before writing anything.
wrapper="$PROJECT_ROOT/scripts/verify.sh"
wrapper_is_ours=0
if [ -e "$wrapper" ]; then
  if grep -qE 'crew-host-wrapper|CREW_MODE=host' "$wrapper"; then
    wrapper_is_ours=1
  else
    printf 'error: scripts/verify.sh exists and is not the crew wrapper: %s\n' "$wrapper" >&2
    printf 'Left alone, this file hides the crew checks behind your own script.\n' >&2
    printf 'How to fix it:\n' >&2
    printf '  1. Move your checks into scripts/verify.d/ (one *.sh per check; the\n' >&2
    printf '     wrapper runs them all, in name order).\n' >&2
    printf '  2. Move the current script aside, then run this installer again.\n' >&2
    printf '  3. Run ./scripts/verify.sh and read the verdict.\n' >&2
    exit 1
  fi
fi

printf 'hire: crew at %s\n' "$CREW_ROOT"
crew_tag=""
if [ "$(git -C "$CREW_ROOT" rev-parse --show-toplevel 2>/dev/null || true)" = "$CREW_ROOT" ]; then
  crew_tag="$(git -C "$CREW_ROOT" describe --tags --always 2>/dev/null || true)"
fi
if [ -n "$crew_tag" ]; then
  printf 'hire: crew version %s\n' "$crew_tag"
else
  printf 'hire: crew version unknown (not its own git checkout)\n'
fi
printf 'hire: host %s\n' "$PROJECT_ROOT"
if [ "$dry_run" -eq 1 ]; then
  printf 'dry run: nothing will be written\n'
fi
if [ -n "$product_paths_arg" ]; then
  product_paths_line="product_paths=$product_paths_arg"
else
  product_paths_line="# product_paths="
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

# Skills are toggled in skills.conf, not here.

max_attempts=3
max_turns=40

# Task size: a brief marked Size: small must stay within this many changed lines.
# small_diff_limit=200

# Optional risk-scaled review: off is the default; high_risk_paths= has no
# guessed default and adds a second fresh reviewer when on.
# review_by_risk=off
# high_risk_paths=

# Commit history brief check: warn (first release), on (fail missing trailers)
# or off. product_paths= lists the paths the check treats as product code; no
# default is guessed, and SCOPE_PATHS overrides it per run.
$product_paths_line
require_task_trailer=warn

# Optional stack notes, from $crew_name/agents/skills/stacks/: node or python.
# stack_notes=

# Optional: the top-level paths this project requires. Unset, an unlisted
# top-level folder is a notice; set, every folder must be listed here.
# layout=src tests docs

# Optional model labels: one word per role, a label for the harness, not a
# setting the crew can apply. Uncomment the ones this project records.
# model.all=
EOF
      for role in $roles; do printf '# model.%s=\n' "$role"; done
    } >"$conf"
    require_written "$conf"
  fi
fi

# skills.conf ----------------------------------------------------------------
skills_conf="$PROJECT_ROOT/skills.conf"
if [ -e "$skills_conf" ]; then
  printf '  keep    skills.conf (exists; not overwritten)\n'
else
  printf '  write   skills.conf (default skill toggles)\n'
  if [ "$dry_run" -eq 0 ]; then
    sed -e "s|roleworks/|$crew_name/|g" "$templates/skills.host.conf" >"$skills_conf"
    require_written "$skills_conf"
  fi
fi

# .gitignore -----------------------------------------------------------------
# Task scratch lives at the host root now, so the host must ignore it. One marked
# block, written once, never duplicated.
ignore="$PROJECT_ROOT/.gitignore"
scratch_marker='roleworks:scratch'
if [ -e "$ignore" ] && grep -qF "$scratch_marker" "$ignore"; then
  printf '  keep    .gitignore (task scratch already ignored)\n'
else
  if [ -e "$ignore" ]; then
    printf '  append  .gitignore (task scratch)\n'
  else
    printf '  write   .gitignore (task scratch)\n'
  fi
  if [ "$dry_run" -eq 0 ]; then
    {
      [ -e "$ignore" ] && [ -n "$(tail -c 1 "$ignore" 2>/dev/null)" ] && printf '\n'
      cat <<'EOF'
# roleworks:scratch: task scratch from the crew (briefs, test reports, review
# notes). Never committed; durable decisions belong in docs/decisions/.
.crew/
EOF
    } >>"$ignore"
    require_written "$ignore"
  fi
fi

# scripts/verify.sh ---------------------------------------------------------
if [ "$wrapper_is_ours" -eq 1 ]; then
  printf '  keep    scripts/verify.sh (exists; not overwritten)\n'
else
  printf '  write   scripts/verify.sh (host wrapper)\n'
  if [ "$dry_run" -eq 0 ]; then
    mkdir -p "$PROJECT_ROOT/scripts"
    cp "$templates/verify.host.sh" "$wrapper"
    chmod +x "$wrapper"
    require_written "$wrapper"
  fi
fi

# AGENTS.md -----------------------------------------------------------------
agents_md="$PROJECT_ROOT/AGENTS.md"
block() {
  cat <<EOF
<!-- roleworks:begin -->
## Roleworks crew

This project is staffed through the Roleworks crew in \`$crew_name/\`. Read
\`AGENTS.md\` (this file), \`roster.conf\` for the enabled roles and
\`skills.conf\` for the enabled skills, then \`$crew_name/docs/hiring.md\` for what
the crew owns versus what this project owns. Never edit the crew folder:
project-specific roles and skills go in \`crew-local/\` at the crew's relative
paths, and are named in \`roster.conf\` and toggled in \`skills.conf\`.
<!-- roleworks:end -->
EOF
}

if [ ! -e "$agents_md" ]; then
  printf '  write   AGENTS.md (from the crew scaffold, for %s)\n' "$project_name"
  if [ "$dry_run" -eq 0 ]; then
    sed -e "s|roleworks/|$crew_name/|g" -e "s|<crew>|$crew_name|g" \
      -e "s|<project>|$project_name|g" \
      "$templates/AGENTS.host.md" >"$agents_md"
    require_written "$agents_md"
  fi
elif grep -qF 'roleworks:begin' "$agents_md"; then
  printf '  keep    AGENTS.md (already carries the crew block)\n'
else
  printf '  append  AGENTS.md (marked crew block)\n'
  if [ "$dry_run" -eq 0 ]; then
    printf '\n' >>"$agents_md"
    block >>"$agents_md"
    require_written "$agents_md"
  fi
fi

# Optional CI adapter --------------------------------------------------------
# Only written with --with-ci; absent the flag nothing CI-related is touched
# and the manual copy step is printed instead.
case "$ci_action" in
  write)
    rel_target="${ci_target#"$PROJECT_ROOT/"}"
    printf '  write   %s (CI adapter from agents/templates/ci/)\n' "$rel_target"
    if [ "$dry_run" -eq 0 ]; then
      mkdir -p "$(dirname -- "$ci_target")"
      cp "$ci_source" "$ci_target"
      require_written "$ci_target"
    fi
    ;;
  keep)
    rel_target="${ci_target#"$PROJECT_ROOT/"}"
    printf '  keep    %s (already matches the template)\n' "$rel_target"
    ;;
  *)
    printf '  --      no CI file written; copy %s/agents/templates/ci/verify.github.yml to\n' "$crew_name"
    printf '          .github/workflows/verify.yml (or verify.gitlab-ci.yml to .gitlab-ci.yml),\n'
    printf '          or re-run with --with-ci github|gitlab, then set branch protection.\n'
    ;;
esac

printf '\n'
if [ "$dry_run" -eq 1 ]; then
  printf 'dry run: nothing written.\n'
  exit 0
fi

# The install is proven here, not in the first gate run.
validator="$CREW_ROOT/scripts/check-crew.sh"
if [ -f "$validator" ]; then
  if ! PROJECT_ROOT="$PROJECT_ROOT" bash "$validator"; then
    printf 'hire: the roster written above does not validate against this crew.\n' >&2
    printf 'Fix the lines it names, or move the crew folder, then hire again.\n' >&2
    exit 1
  fi
  printf '\n'
fi

printf 'hired. Next: review roster.conf and skills.conf, rewrite the project parts of AGENTS.md,\n'
printf 'then run\n'
printf '  ./scripts/verify.sh\n'
if [ -z "$with_ci" ]; then
  printf 'To add a CI adapter, copy %s/agents/templates/ci/verify.github.yml to\n' "$crew_name"
  printf '.github/workflows/verify.yml (or verify.gitlab-ci.yml to .gitlab-ci.yml), or re-run\n'
  printf 'with --with-ci github|gitlab. Then set branch protection (docs/branch-protection.md).\n'
fi
printf 'Optionally copy %s/agents/templates/CODEOWNERS.host to .github/CODEOWNERS and\n' "$crew_name"
printf '%s/agents/templates/REVIEW.host.md to REVIEW.md (never auto-overwritten).\n' "$crew_name"
printf 'Optionally install hooks: bash %s/scripts/install-hooks.sh (pre-commit) and\n' "$crew_name"
printf 'bash %s/scripts/install-hooks.sh --commit-msg (adds Crew-Task from the open brief).\n' "$crew_name"
if [ -z "$product_paths_arg" ]; then
  printf 'Set product_paths= in roster.conf (or pass --product-paths next time) to enable\n'
  printf 'diff scope and the history trailer check without guessing a default.\n'
fi
