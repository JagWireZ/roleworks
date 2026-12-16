#!/usr/bin/env bash
# Regression tests for the repository's own checks. Each case runs against a
# throwaway copy, so the working tree is never modified.
#
# This is not a project check: REQUIRE_TOOLING=1 still means "the host's
# stack was verified", not "the crew's scripts pass".
#
# Roots: PROJECT_ROOT (the environment variable wins, otherwise the parent of
# this script's folder) is where the fixtures run; SCRIPT_DIR is where this
# script and the checks it copies live, so the same file works from a host that
# keeps the crew in a subfolder. Fixture git calls use `git -C <fixture>`.
set -uo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd -P)" || exit 1
root="$(cd -- "$SCRIPT_DIR/.." >/dev/null 2>&1 && pwd -P)" || exit 1
PROJECT_ROOT="${PROJECT_ROOT:-$root}"
cd "$PROJECT_ROOT" || exit 1
# Fixtures are self-contained: each one resolves its own root from its own
# script location, so a host root or mode inherited from the caller must not
# reach them (verify.sh exports both before it runs this file).
unset PROJECT_ROOT
unset CREW_MODE
work="$(mktemp -d "${TMPDIR:-/tmp}/roleworks-selftest.XXXXXX")" || {
  printf 'selftest: could not create a temporary directory\n' >&2
  exit 1
}
trap 'rm -rf "$work"' EXIT

pass=0
fail=0
skip=0

ok() { pass=$((pass + 1)); printf 'ok   %s\n' "$1"; }
no() { fail=$((fail + 1)); printf 'FAIL %s\n' "$1"; }
skipped() { skip=$((skip + 1)); printf 'skip %s\n' "$1"; }
dump() { printf '%s\n' "$1" | sed 's/^/     | /'; }

expect_exit() {
  local name="$1" want="$2" got="$3"
  if [ "$want" -eq "$got" ]; then
    ok "$name"
  else
    no "$name (expected exit $want, got $got)"
    [ -n "${4:-}" ] && dump "$4"
  fi
}

expect_contains() {
  local name="$1" pattern="$2" text="$3"
  if printf '%s\n' "$text" | grep -qE "$pattern"; then
    ok "$name"
  else
    no "$name (no match for /$pattern/)"
    dump "$text"
  fi
}

expect_not_contains() {
  local name="$1" pattern="$2" text="$3"
  if printf '%s\n' "$text" | grep -qE "$pattern"; then
    no "$name (unexpected match for /$pattern/)"
    dump "$text"
  else
    ok "$name"
  fi
}

make_fixture() {
  local dir="$1"
  mkdir -p "$dir/scripts"
  cp "$root/scripts/verify.sh" "$root/scripts/check-licenses.sh" \
    "$root/scripts/check-scope.sh" "$dir/scripts/"
  chmod +x "$dir/scripts/"*.sh
  git -C "$dir" init -q -b master
  git -C "$dir" config user.email selftest@example.invalid
  git -C "$dir" config user.name selftest
}

license_case() {
  local name="$1" expr="$2" want="$3" dir out rc
  dir="$work/lic-$name"
  mkdir -p "$dir/scripts" "$dir/node_modules/fake-pkg"
  cp "$root/scripts/check-licenses.sh" "$dir/scripts/"
  printf '{"name":"fake-pkg","version":"1.0.0","license":"%s"}' "$expr" \
    >"$dir/node_modules/fake-pkg/package.json"
  out="$(cd "$dir" && bash scripts/check-licenses.sh 2>&1)"
  rc=$?
  expect_exit "license: $expr -> $want" "$want" "$rc" "$out"
}

printf 'selftest: verifies against copies in %s\n' "$work"

# Fresh copy and strict mode -------------------------------------------------
d="$work/fresh"
make_fixture "$d"
out="$(cd "$d" && bash scripts/verify.sh 2>&1)"
rc=$?
expect_exit "fresh copy passes with no setup" 0 "$rc" "$out"
expect_contains "fresh copy says no project check ran" 'No project check ran' "$out"
out="$(cd "$d" && REQUIRE_TOOLING=1 bash scripts/verify.sh 2>&1)"
rc=$?
expect_exit "strict mode refuses an empty repository" 1 "$rc" "$out"

# Scope ---------------------------------------------------------------------
d="$work/scope-in"
make_fixture "$d"
mkdir -p "$d/src"
printf 'a\n' >"$d/src/a.txt"
git -C "$d" add -A && git -C "$d" commit -qm base
printf 'b\n' >"$d/src/b.txt"
out="$(cd "$d" && SCOPE_PATHS="src/" bash scripts/verify.sh 2>&1)"
rc=$?
expect_exit "scope: a change inside the allowed paths passes" 0 "$rc" "$out"
expect_contains "summary counts the skipped checks" 'skipped [0-9]+, failed 0' "$out"
expect_not_contains "summary never says all passed when a check was skipped" \
  'All [0-9]+ check\(s\) passed' "$out"

printf 'x\n' >"$d/notes.txt"
out="$(cd "$d" && SCOPE_PATHS="src/" bash scripts/verify.sh --only scope 2>&1)"
rc=$?
expect_exit "scope: an outside file fails even when only scope runs" 1 "$rc" "$out"
expect_contains "scope names the offending file" 'notes\.txt' "$out"

out="$(cd "$d" && bash scripts/verify.sh --only no-such-check 2>&1)"
rc=$?
expect_exit "an unknown --only name fails instead of passing" 2 "$rc" "$out"

d="$work/scope-clean"
make_fixture "$d"
mkdir -p "$d/src"
printf 'a\n' >"$d/src/a.txt"
git -C "$d" add -A && git -C "$d" commit -qm base
out="$(cd "$d" && SCOPE_PATHS="src/" bash scripts/check-scope.sh src/ 2>&1)"
rc=$?
expect_exit "scope: a clean tree at the base fails loudly" 1 "$rc" "$out"
expect_contains "scope explains why it cannot compare" 'nothing to compare' "$out"

d="$work/scope-unicode"
make_fixture "$d"
mkdir -p "$d/src"
printf 'a\n' >"$d/src/a.txt"
git -C "$d" add -A && git -C "$d" commit -qm base
printf 'b\n' >"$d/src/café x.txt"
out="$(cd "$d" && SCOPE_PATHS="src/" bash scripts/check-scope.sh src/ 2>&1)"
rc=$?
expect_exit "scope: a non-ASCII path inside src/ is allowed" 0 "$rc" "$out"

# License expressions -------------------------------------------------------
if command -v node >/dev/null 2>&1; then
  license_case and-copyleft-first "MIT AND GPL-3.0" 1
  license_case and-copyleft-last "GPL-3.0 AND MIT" 1
  license_case and-three "MIT AND ISC AND GPL-3.0" 1
  license_case paren-and "(MIT OR Apache-2.0) AND GPL-3.0" 1
  license_case or-choice "GPL-3.0 OR MIT" 0
  license_case single-copyleft "GPL-3.0-only" 1
  license_case with-exception "Apache-2.0 WITH LLVM-exception" 0
  license_case single-permissive "MIT" 0
else
  skipped "license expression cases (node not installed)"
fi

# Hook and check selection ---------------------------------------------------
if command -v npm >/dev/null 2>&1 && command -v node >/dev/null 2>&1; then
  d="$work/hook"
  make_fixture "$d"
  cp "$root/scripts/install-hooks.sh" "$d/scripts/"
  cat >"$d/package.json" <<'JSON'
{"name":"selftest-fixture","version":"1.0.0","private":true,"scripts":{"test":"node -e \"process.exit(1)\""}}
JSON
  printf 'node_modules/\n' >"$d/.gitignore"
  git -C "$d" add -A >/dev/null 2>&1
  git -C "$d" commit -qm base >/dev/null 2>&1
  (cd "$d" && bash scripts/install-hooks.sh >/dev/null 2>&1)

  out="$(cd "$d" && bash scripts/verify.sh --list 2>&1)"
  rc=$?
  expect_exit "--list exits 0" 0 "$rc" "$out"
  expect_contains "--list names the test check" '^test$' "$out"

  out="$(cd "$d" && bash scripts/verify.sh --only test 2>&1)"
  rc=$?
  expect_exit "--only test runs one check and keeps its exit status" 1 "$rc" "$out"

  printf 'x\n' >"$d/file.txt"
  git -C "$d" add -A >/dev/null 2>&1
  git -C "$d" commit -qm "should be blocked" >/dev/null 2>&1
  rc=$?
  if [ "$rc" -ne 0 ]; then
    ok "pre-commit hook blocks a commit whose checks fail"
  else
    no "pre-commit hook blocks a commit whose checks fail"
  fi

  git -C "$d" commit -qm "bypass" --no-verify >/dev/null 2>&1
  rc=$?
  expect_exit "the hook remains bypassable on purpose" 0 "$rc"
else
  skipped "pre-commit hook and check selection (npm or node not installed)"
fi

# Hiring a crew -------------------------------------------------------------
if [ -f "$root/scripts/hire.sh" ] && [ -f "$root/agents/templates/AGENTS.host.md" ] &&
  [ -f "$root/agents/templates/verify.host.sh" ]; then
  hire_fixture() { # dir [crew folder name] -- a host git root with a minimal crew
    local d="$1" name="${2:-crew}"
    mkdir -p "$d/$name/scripts" "$d/$name/agents/templates"
    cp "$root/scripts/hire.sh" "$d/$name/scripts/"
    cp "$root/agents/templates/AGENTS.host.md" "$root/agents/templates/skills.host.conf" \
      "$root/agents/templates/verify.host.sh" "$d/$name/agents/templates/"
    printf '# fixture crew\n' >"$d/$name/CREW.md"
    git -C "$d" init -q -b master
  }

  d="$work/hire-fresh"
  mkdir -p "$d"
  hire_fixture "$d"
  out="$(cd "$d" && bash crew/scripts/hire.sh 2>&1)"
  rc=$?
  expect_exit "hire: a fresh host is installed" 0 "$rc" "$out"
  expect_not_contains "hire: the roster carries no version" '^crew_version=' \
    "$(cat "$d/roster.conf" 2>/dev/null)"
  expect_contains "hire: the roster points at the crew folder" \
    '^crew_dir=crew$' "$(cat "$d/roster.conf" 2>/dev/null)"
  expect_contains "hire: writes skills.conf with default toggles" \
    '^handoff=on$' "$(cat "$d/skills.conf" 2>/dev/null)"
  expect_contains "hire: compliance skills default to off" \
    '^hipaa=off$' "$(cat "$d/skills.conf" 2>/dev/null)"
  expect_not_contains "hire: the default roster carries no skills lists" \
    '^skills\.' "$(cat "$d/roster.conf" 2>/dev/null)"
  expect_contains "hire: writes the host contract for this project" \
    'hire-fresh' "$(cat "$d/AGENTS.md" 2>/dev/null)"
  # The entry rule is the trigger: a plain request must start the crew, and no
  # session may ask the human which role to use.
  hired="$(cat "$d/AGENTS.md" 2>/dev/null)"
  expect_contains "crew trigger: the contract sends every request to the Captain" \
    'Every request goes through the Captain first' "$hired"
  expect_contains "crew gate: no prompt is exempt from the team" \
    'no size exemption' "$hired"
  expect_contains "crew gate: the route runs the task check" \
    '`task` check' "$hired"
  expect_contains "crew gate: the definition of done records the task" \
    'The task is recorded under' "$hired"
  expect_contains "crew trigger: the Captain continues as Builder in one session" \
    'continues as Builder' "$hired"
  expect_contains "crew trigger: the one-line role banner is defined" \
    '\[crew\] <role>' "$hired"
  expect_not_contains "crew trigger: no session asks which role you are" \
    'If no role is named, ask which one you are|the human names your role' "$hired"
  expect_contains "crew banner: the role catalog repeats the line" \
    '\[crew\] <role>' "$(cat "$root/agents/roles/README.md" 2>/dev/null)"
  expect_contains "crew banner: the scaffold keeps the assembly log" \
    'assembly\.md' "$hired"
  if [ -f "$root/agents/prompts/assembly-log.md" ]; then
    ok "crew banner: the assembly log template ships"
  else
    no "crew banner: the assembly log template ships"
  fi
  # The review loop: the reports are files, and the Captain hands the review on
  # and records its outcome instead of ending at "start an Inspector session".
  expect_contains "crew loop: the scaffold returns the review to the Captain" \
    'review\.md' "$hired"
  expect_contains "crew loop: the Captain records a changes-requested outcome" \
    'CHANGES REQUESTED' "$hired"
  if [ -f "$root/agents/prompts/build-report.md" ]; then
    ok "crew loop: the build report template ships"
  else
    no "crew loop: the build report template ships"
  fi
  expect_contains "crew loop: Builder hands off a checked report file" \
    'build-report\.md' "$(cat "$root/agents/roles/builder.md" 2>/dev/null)"
  expect_contains "crew loop: Gauntlet hands off a checked report file" \
    'test-report\.md' "$(cat "$root/agents/roles/gauntlet.md" 2>/dev/null)"
  expect_contains "crew loop: the Captain closes the task" \
    'assembly\.md' "$(cat "$root/agents/roles/captain.md" 2>/dev/null)"
  if [ -x "$d/scripts/verify.sh" ]; then
    ok "hire: writes an executable host wrapper"
  else
    no "hire: writes an executable host wrapper"
  fi
  if [ ! -e "$d/crew-local" ]; then
    ok "hire: leaves the optional overlay absent"
  else
    no "hire: leaves the optional overlay absent"
  fi
  expect_not_contains "hire: model labels are written commented out" '^model\.' \
    "$(cat "$d/roster.conf" 2>/dev/null)"
  expect_contains "hire: the default roster carries the model labels as comments" \
    '^# model\.all=$' "$(cat "$d/roster.conf" 2>/dev/null)"
  expect_contains "hire: the default roster names the optional stack_notes key" \
    '^# stack_notes=$' "$(cat "$d/roster.conf" 2>/dev/null)"
  expect_contains "hire: the default roster names the optional layout key" \
    '^# layout=' "$(cat "$d/roster.conf" 2>/dev/null)"
  expect_contains "hire: the host ignores task scratch at its root" \
    '^\.crew/$' "$(cat "$d/.gitignore" 2>/dev/null)"
  expect_contains "hire: an unversioned crew folder is named as such" \
    'crew version unknown' "$out"
  out="$(cd "$d" && bash crew/scripts/hire.sh 2>&1)"
  rc=$?
  expect_exit "hire: a second run is not refused" 0 "$rc" "$out"
  if [ "$(grep -cF 'roleworks:scratch' "$d/.gitignore" 2>/dev/null)" = 1 ]; then
    ok "hire: the .gitignore block is written once"
  else
    no "hire: the .gitignore block is written once"
    dump "$(cat "$d/.gitignore" 2>/dev/null)"
  fi

  d="$work/hire-renamed"
  mkdir -p "$d"
  hire_fixture "$d" crew-kit
  out="$(cd "$d" && bash crew-kit/scripts/hire.sh 2>&1)"
  rc=$?
  expect_exit "hire: a crew folder with another name is installed" 0 "$rc" "$out"
  expect_contains "hire: the roster names the crew folder it found" \
    '^crew_dir=crew-kit$' "$(cat "$d/roster.conf" 2>/dev/null)"
  expect_contains "hire: skills.conf names the real crew folder" \
    'crew-kit/agents/skills/README\.md' "$(cat "$d/skills.conf" 2>/dev/null)"
  expect_not_contains "hire: no bare crew name is left in the host contract" \
    'roleworks' "$(cat "$d/AGENTS.md" 2>/dev/null)"
  expect_contains "hire: the host contract names the real crew folder" \
    'git -C crew-kit describe' "$(cat "$d/AGENTS.md" 2>/dev/null)"

  d="$work/hire-elsewhere"
  mkdir -p "$d/x"
  hire_fixture "$d/x" crew
  git -C "$d" init -q -b master
  out="$(cd "$d" && PROJECT_ROOT="$d" bash "$d/x/crew/scripts/hire.sh" 2>&1)"
  rc=$?
  expect_exit "hire: a crew that is not a direct child of the root is refused" 1 "$rc" "$out"
  expect_contains "hire: the refusal names the expected parent folder" 'direct child' "$out"
  if [ ! -e "$d/roster.conf" ] && [ ! -e "$d/skills.conf" ] && [ ! -e "$d/AGENTS.md" ]; then
    ok "hire: that refusal writes nothing at the root"
  else
    no "hire: that refusal writes nothing at the root"
  fi

  d="$work/hire-own-wrapper"
  mkdir -p "$d"
  hire_fixture "$d"
  mkdir -p "$d/scripts"
  printf 'printf "host own checks\\n"\n' >"$d/scripts/verify.sh"
  out="$(cd "$d" && bash crew/scripts/hire.sh 2>&1)"
  rc=$?
  expect_exit "hire: an existing verify.sh it did not write is refused" 1 "$rc" "$out"
  expect_contains "hire: the refusal names verify.d/ as the route" 'verify\.d/' "$out"
  expect_contains "hire: the refused run leaves the host script alone" \
    'host own checks' "$(cat "$d/scripts/verify.sh")"
  if [ ! -e "$d/roster.conf" ] && [ ! -e "$d/skills.conf" ] && [ ! -e "$d/AGENTS.md" ] && [ ! -e "$d/.gitignore" ]; then
    ok "hire: the wrapper refusal writes nothing"
  else
    no "hire: the wrapper refusal writes nothing"
  fi

  d="$work/hire-existing"
  mkdir -p "$d"
  hire_fixture "$d"
  printf '# AGENTS.md\n\n# mine\n' >"$d/AGENTS.md"
  printf 'roles=captain\n' >"$d/roster.conf"
  out="$(cd "$d" && bash crew/scripts/hire.sh 2>&1)"
  rc=$?
  expect_exit "hire: an existing host is not refused" 0 "$rc" "$out"
  expect_contains "hire: keeps an existing roster.conf" '^roles=captain$' "$(cat "$d/roster.conf")"
  expect_contains "hire: writes skills.conf beside an existing roster" \
    '^handoff=on$' "$(cat "$d/skills.conf" 2>/dev/null)"
  expect_contains "hire: keeps the host's own contract text" '^# mine$' "$(cat "$d/AGENTS.md")"
  expect_contains "hire: appends a marked crew block" 'roleworks:begin' "$(cat "$d/AGENTS.md")"
  expect_not_contains "hire: the appended block never sends the reader to CREW.md" \
    'CREW\.md' "$(cat "$d/AGENTS.md")"

  d="$work/hire-dry"
  mkdir -p "$d"
  hire_fixture "$d"
  out="$(cd "$d" && bash crew/scripts/hire.sh --dry-run 2>&1)"
  rc=$?
  expect_exit "hire: --dry-run succeeds" 0 "$rc" "$out"
  expect_contains "hire: --dry-run says nothing is written" 'nothing' "$out"
  if [ ! -e "$d/roster.conf" ] && [ ! -e "$d/skills.conf" ] && [ ! -e "$d/AGENTS.md" ] && [ ! -e "$d/scripts" ]; then
    ok "hire: --dry-run writes nothing"
  else
    no "hire: --dry-run writes nothing"
  fi

  d="$work/hire-nested"
  mkdir -p "$d"
  hire_fixture "$d"
  mkdir -p "$d/sub"
  out="$(cd "$d" && PROJECT_ROOT="$d/sub" bash crew/scripts/hire.sh 2>&1)"
  rc=$?
  expect_exit "hire: a nested project directory is refused" 1 "$rc" "$out"
  expect_contains "hire: the refusal names the worktree workaround" 'worktree' "$out"
  if [ -z "$(ls -A "$d/sub")" ]; then
    ok "hire: the refusal writes nothing into the subdirectory"
  else
    no "hire: the refusal writes nothing into the subdirectory"
    dump "$(ls -A "$d/sub")"
  fi

  d="$work/hire-nocrew"
  mkdir -p "$d/scripts"
  cp "$root/agents/templates/verify.host.sh" "$d/scripts/verify.sh"
  out="$(cd "$d" && bash scripts/verify.sh 2>&1)"
  rc=$?
  expect_exit "host wrapper refuses a missing crew folder" 1 "$rc" "$out"
  expect_contains "host wrapper names the missing crew script" 'crew verify script not found' "$out"
else
  skipped "hiring the crew (scripts/hire.sh or host scaffolding absent)"
fi

# Documentation invariants --------------------------------------------------
if [ -f "$root/scripts/check-docs.sh" ]; then
  out="$(PROJECT_ROOT="$root" bash "$root/scripts/check-docs.sh" 2>&1)"
  rc=$?
  expect_exit "documentation invariants hold" 0 "$rc" "$out"
else
  skipped "documentation invariants (scripts/check-docs.sh absent)"
fi

# Host mode: a host checks its own docs, never the crew folder's -------------
if [ -f "$root/scripts/check-docs.sh" ] && [ -f "$root/agents/templates/AGENTS.host.md" ]; then
  d="$work/hostmode"
  crew="$d/roleworks"
  mkdir -p "$crew/scripts" "$crew/docs" "$d/scripts" "$d/crew-local"
  cp "$root/scripts/verify.sh" "$root/scripts/check-licenses.sh" \
    "$root/scripts/check-scope.sh" "$root/scripts/check-docs.sh" "$crew/scripts/"
  printf 'printf "SELFTEST RAN\\n"\n' >"$crew/scripts/selftest.sh"
  printf '# Crew docs\n\n[broken](./missing.md)\n' >"$crew/docs/index.md"
  cp "$root/agents/templates/AGENTS.host.md" "$d/AGENTS.md"
  : >"$d/roster.conf"
  : >"$d/skills.conf"

  out="$(PROJECT_ROOT="$d" bash "$crew/scripts/check-docs.sh" 2>&1)"
  rc=$?
  expect_exit "docs: host mode passes without scanning the crew folder" 0 "$rc" "$out"
  expect_not_contains "docs: host mode never reports a crew-only link" 'missing\.md' "$out"

  out="$(PROJECT_ROOT="$crew" bash "$crew/scripts/check-docs.sh" 2>&1)"
  rc=$?
  expect_exit "docs: crew mode still fails on that link" 1 "$rc" "$out"
  expect_contains "docs: crew mode names the broken link" 'missing\.md' "$out"

  out="$(PROJECT_ROOT="$d" bash "$crew/scripts/verify.sh" 2>&1)"
  rc=$?
  expect_exit "host verify run passes against the host tree" 0 "$rc" "$out"
  expect_not_contains "host verify run never wires in the crew selftest" 'SELFTEST RAN' "$out"

  out="$(PROJECT_ROOT="$d" REQUIRE_TOOLING=1 bash "$crew/scripts/verify.sh" 2>&1)"
  rc=$?
  expect_exit "host strict mode refuses a host with no project check" 1 "$rc" "$out"
  expect_contains "host strict mode names AGENTS.md, which exists there" 'AGENTS\.md' "$out"
  expect_not_contains "host strict mode never points at a CREW.md at the host root" \
    'CREW\.md' "$out"

  out="$(PROJECT_ROOT="$crew" bash "$crew/scripts/verify.sh" --only selftest 2>&1)"
  expect_contains "crew verify run does wire in the crew selftest" 'SELFTEST RAN' "$out"
else
  skipped "host-mode documentation checks (scripts or host template absent)"
fi

# Documentation file list and stale-reference rule ---------------------------
# Each fixture is a host with a crew folder, so check-docs.sh runs in host mode
# and only the fixture's own Markdown is in scope.
if [ -f "$root/scripts/check-docs.sh" ]; then
  docs_fixture() { # host dir
    local dir="$1"
    mkdir -p "$dir/roleworks/scripts"
    cp "$root/scripts/check-docs.sh" "$root/scripts/check-crew.sh" \
      "$dir/roleworks/scripts/"
    printf '# AGENTS.md\n\nFixture contract.\n' >"$dir/AGENTS.md"
    git -C "$dir" init -q -b master
  }

  d="$work/docs-prose"
  docs_fixture "$d"
  printf 'The H2 heading is ordinary prose here.\n' >"$d/notes.md"
  out="$(PROJECT_ROOT="$d" bash "$d/roleworks/scripts/check-docs.sh" 2>&1)"
  rc=$?
  expect_exit "docs: a bare item ID with no checklist name passes" 0 "$rc" "$out"
  expect_contains "docs: a bare item ID is reported as a warning" 'warning:.*H2' "$out"

  d="$work/docs-stale"
  docs_fixture "$d"
  printf 'See TEMP-CHECKLIST.md item H3 for the retired step.\n' >"$d/plan.md"
  out="$(PROJECT_ROOT="$d" bash "$d/roleworks/scripts/check-docs.sh" 2>&1)"
  rc=$?
  expect_exit "docs: a checklist name plus an item ID fails" 1 "$rc" "$out"
  expect_contains "docs: the stale reference names the file" 'plan\.md' "$out"

  d="$work/docs-untracked"
  docs_fixture "$d"
  printf 'Plain filename mentions pass: TEMP-REVIEW-ACTIONS.md.\n' >"$d/kept.md"
  out="$(PROJECT_ROOT="$d" bash "$d/roleworks/scripts/check-docs.sh" 2>&1)"
  rc=$?
  expect_exit "docs: a plain checklist filename mention passes" 0 "$rc" "$out"
  printf '[broken](./missing.md)\n' >"$d/broken.md"
  out="$(PROJECT_ROOT="$d" bash "$d/roleworks/scripts/check-docs.sh" 2>&1)"
  rc=$?
  expect_exit "docs: a new untracked document is still link-checked" 1 "$rc" "$out"
  expect_contains "docs: the broken link names the untracked file" 'broken\.md' "$out"
else
  skipped "documentation file list and stale references (check-docs.sh absent)"
fi

# Crew config validator ------------------------------------------------------
# Every case builds its own roster and its own minimal crew tree, so nothing
# depends on this repository's own roster.conf (there is none).
if [ -f "$root/scripts/check-crew.sh" ]; then
  crew_skill() { # dir name owner
    local dir="$1" name="$2" owner="$3"
    {
      printf '<!-- crew-skill\n'
      printf 'owner: %s\n' "$owner"
      printf 'stacks: any\n'
      printf -- '-->\n\n'
      printf '# %s\n\nScope: fixture skill.\n' "$name"
    } >"$dir/crew/agents/skills/$name.md"
  }

  crew_fixture() { # dir
    local dir="$1" role
    mkdir -p "$dir/scripts" "$dir/crew/agents/roles" "$dir/crew/agents/skills/stacks"
    cp "$root/scripts/check-crew.sh" "$dir/scripts/"
    for role in captain builder gauntlet inspector; do
      printf '# %s\n' "$role" >"$dir/crew/agents/roles/$role.md"
    done
    crew_skill "$dir" handoff any
    crew_skill "$dir" add-feature builder
    crew_skill "$dir" review-diff inspector
    printf '# Node stack notes\n' >"$dir/crew/agents/skills/stacks/node.md"
  }

  crew_config() { # dir
    cat >"$1/roster.conf" <<'CONF'
# fixture roster
crew_dir=crew
roles=captain builder inspector
stack_notes=node
max_attempts=2
max_turns=10
CONF
    cat >"$1/skills.conf" <<'CONF'
# fixture skill toggles
handoff=on
add-feature=on
review-diff=on
CONF
  }

  # Portable in-place edit: BSD sed has no `-i ''` that GNU sed accepts.
  crew_edit() {
    local file="$1"
    shift
    sed "$@" "$file" >"$file.new" && mv "$file.new" "$file"
  }

  crew_case() { # name want dir [pattern]
    local name="$1" want="$2" dir="$3" pattern="${4:-}" out rc
    out="$(cd "$dir" && bash scripts/check-crew.sh 2>&1)"
    rc=$?
    expect_exit "crew: $name" "$want" "$rc" "$out"
    if [ -n "$pattern" ]; then
      expect_contains "crew: $name names the offending line" "$pattern" "$out"
    fi
  }

  d="$work/crew-valid"
  crew_fixture "$d"
  crew_config "$d"
  crew_case "a valid config passes" 0 "$d" 'roster\.conf is valid'

  d="$work/crew-tiered"
  crew_fixture "$d"
  crew_config "$d"
  mkdir -p "$d/crew/agents/skills/roles"
  mv "$d/crew/agents/skills/add-feature.md" "$d/crew/agents/skills/roles/add-feature.md"
  crew_case "a skill in a tier directory validates" 0 "$d" 'roster\.conf is valid'

  d="$work/crew-none"
  crew_fixture "$d"
  crew_case "no config is skipped with exit 3" 3 "$d" 'no roster\.conf'

  d="$work/crew-print"
  crew_fixture "$d"
  crew_config "$d"
  out="$(cd "$d" && bash scripts/check-crew.sh --print crew_dir 2>&1)"
  rc=$?
  expect_exit "crew: --print exits 0 with a config" 0 "$rc" "$out"
  expect_contains "crew: --print returns the configured value" '^crew$' "$out"

  d="$work/crew-print-slash"
  crew_fixture "$d"
  crew_config "$d"
  printf 'layout=src/ tests\n' >>"$d/roster.conf"
  out="$(cd "$d" && bash scripts/check-crew.sh --print layout 2>&1)"
  rc=$?
  expect_exit "crew: --print accepts a layout list" 0 "$rc" "$out"
  expect_contains "crew: a trailing slash is normalized away" '^src tests$' "$out"
  crew_case "a layout list validates" 0 "$d"

  d="$work/crew-print-none"
  crew_fixture "$d"
  out="$(cd "$d" && bash scripts/check-crew.sh --print crew_dir 2>&1)"
  rc=$?
  expect_exit "crew: --print with no config exits 3" 3 "$rc" "$out"

  d="$work/crew-verify"
  crew_fixture "$d"
  cp "$root/scripts/verify.sh" "$d/scripts/"
  out="$(cd "$d" && bash scripts/verify.sh --only crew 2>&1)"
  rc=$?
  expect_exit "crew: verify --only crew exits 0 when there is no config" 0 "$rc" "$out"
  expect_contains "crew: verify counts a missing config as skipped" '    skipped' "$out"
  expect_not_contains "crew: verify never counts a missing config as ok" '    ok' "$out"

  d="$work/crew-role"
  crew_fixture "$d"
  crew_config "$d"
  crew_edit "$d/roster.conf" 's/^roles=.*/roles=captain builder inspector ghost/'
  crew_case "a role with no file fails" 1 "$d" 'roster\.conf:[0-9]+: .*ghost'

  d="$work/crew-skill"
  crew_fixture "$d"
  crew_config "$d"
  printf 'ghost-skill=on\n' >>"$d/skills.conf"
  crew_case "a skill that does not exist fails" 1 "$d" 'skills\.conf:[0-9]+: .*ghost-skill'

  d="$work/crew-skill-value"
  crew_fixture "$d"
  crew_config "$d"
  crew_edit "$d/skills.conf" 's/^add-feature=on$/add-feature=maybe/'
  crew_case "an invalid skill toggle fails" 1 "$d" 'skills\.conf:[0-9]+: .*must be on or off'

  d="$work/crew-skill-off-unknown"
  crew_fixture "$d"
  crew_config "$d"
  printf 'ghost-skill=off\n' >>"$d/skills.conf"
  crew_case "an unknown skill fails even when off" 1 "$d" 'skills\.conf:[0-9]+: .*ghost-skill'

  d="$work/crew-skill-duplicate"
  crew_fixture "$d"
  crew_config "$d"
  printf 'handoff=on\n' >>"$d/skills.conf"
  crew_case "a duplicate skill toggle fails" 1 "$d" 'duplicate skill'

  d="$work/crew-skills-missing"
  crew_fixture "$d"
  crew_config "$d"
  rm "$d/skills.conf"
  crew_case "a missing skills.conf fails" 1 "$d" 'no skills\.conf'

  d="$work/crew-skills-print"
  crew_fixture "$d"
  crew_config "$d"
  out="$(cd "$d" && bash scripts/check-crew.sh --print skills 2>&1)"
  rc=$?
  expect_exit "crew: --print skills exits 0" 0 "$rc" "$out"
  expect_contains "crew: --print skills returns the enabled list" \
    '^handoff add-feature review-diff$' "$out"

  d="$work/crew-skills-disabled"
  crew_fixture "$d"
  crew_config "$d"
  crew_edit "$d/skills.conf" 's/^add-feature=on$/add-feature=off/'
  out="$(cd "$d" && bash scripts/check-crew.sh --print skills 2>&1)"
  rc=$?
  expect_exit "crew: a disabled skill still validates" 0 "$rc" "$out"
  expect_not_contains "crew: a disabled skill is not in --print skills" \
    'add-feature' "$out"

  d="$work/crew-skill-missing-overlay-owner"
  crew_fixture "$d"
  crew_skill "$d" add-test gauntlet
  crew_config "$d"
  printf 'add-test=on\n' >>"$d/skills.conf"
  crew_case "an enabled skill whose owner role is not enabled still validates" 0 "$d"

  d="$work/crew-stack"
  crew_fixture "$d"
  crew_config "$d"
  crew_edit "$d/roster.conf" 's/^stack_notes=.*/stack_notes=python/'
  crew_case "a stack note that does not exist fails" 1 "$d" 'roster\.conf:[0-9]+: .*python'

  d="$work/crew-inspector"
  crew_fixture "$d"
  crew_config "$d"
  crew_edit "$d/roster.conf" 's/^roles=.*/roles=captain builder/'
  crew_case "builder without inspector fails the floor" 1 "$d" 'roster\.conf:[0-9]+: .*Inspector floor'

  d="$work/crew-attempts"
  crew_fixture "$d"
  crew_config "$d"
  crew_edit "$d/roster.conf" 's/^max_attempts=.*/max_attempts=4/'
  crew_case "max_attempts above the ceiling fails" 1 "$d" 'roster\.conf:[0-9]+: .*max_attempts 4'

  d="$work/crew-turns"
  crew_fixture "$d"
  crew_config "$d"
  crew_edit "$d/roster.conf" 's/^max_turns=.*/max_turns=forty/'
  crew_case "a non-numeric max_turns fails" 1 "$d" 'roster\.conf:[0-9]+: .*max_turns must be a number'

  d="$work/crew-legacy-version"
  crew_fixture "$d"
  crew_config "$d"
  printf 'crew_version=0.2.0\n' >>"$d/roster.conf"
  crew_case "a legacy crew_version key is accepted and ignored" 0 "$d"

  d="$work/crew-dir"
  crew_fixture "$d"
  crew_config "$d"
  crew_edit "$d/roster.conf" 's/^crew_dir=.*/crew_dir=missing-crew/'
  crew_case "a missing crew_dir fails" 1 "$d" 'roster\.conf:[0-9]+: .*missing-crew'

  d="$work/crew-unknown"
  crew_fixture "$d"
  crew_config "$d"
  printf 'staffing=all\n' >>"$d/roster.conf"
  crew_case "an unknown key fails" 1 "$d" 'roster\.conf:[0-9]+: .*staffing'

  d="$work/crew-owner"
  crew_fixture "$d"
  crew_config "$d"
  printf 'skills.all=handoff\n' >>"$d/roster.conf"
  crew_case "a legacy skills key fails and names skills.conf" 1 "$d" \
    'roster\.conf:[0-9]+: .*skills\.conf'

  d="$work/crew-duplicate"
  crew_fixture "$d"
  crew_config "$d"
  printf 'roles=inspector\n' >>"$d/roster.conf"
  crew_case "a duplicate key fails" 1 "$d" 'roster\.conf:[0-9]+: .*duplicate key'

  d="$work/crew-malformed"
  crew_fixture "$d"
  crew_config "$d"
  printf 'roles captain\n' >>"$d/roster.conf"
  crew_case "a line that is not key=value fails" 1 "$d" 'roster\.conf:[0-9]+: .*neither a comment'

  d="$work/crew-url"
  crew_fixture "$d"
  crew_config "$d"
  printf 'overlay_dir=https://example.invalid/crew\n' >>"$d/roster.conf"
  crew_case "a URL in a value fails" 1 "$d" 'roster\.conf:[0-9]+: .*URLs'

  d="$work/crew-noheader"
  crew_fixture "$d"
  crew_config "$d"
  crew_edit "$d/crew/agents/skills/add-feature.md" '1,5d'
  crew_case "a skill with no header fails" 1 "$d" 'skills\.conf:[0-9]+: .*has no <!-- crew-skill'

  d="$work/crew-badheader"
  crew_fixture "$d"
  crew_config "$d"
  crew_edit "$d/crew/agents/skills/add-feature.md" 's/^owner: builder$/owner: Builder!*/'
  crew_case "a malformed owner header fails" 1 "$d" 'skills\.conf:[0-9]+: .*malformed owner'

  d="$work/crew-model"
  crew_fixture "$d"
  crew_config "$d"
  printf 'model.all=sonnet\nmodel.builder=haiku\n' >>"$d/roster.conf"
  crew_case "model labels validate" 0 "$d" 'roster\.conf is valid'

  d="$work/crew-model-role"
  crew_fixture "$d"
  crew_config "$d"
  printf 'model.nobody=x\n' >>"$d/roster.conf"
  crew_case "a model label for a role that is not enabled fails" 1 "$d" 'roster\.conf:[0-9]+: .*nobody'

  d="$work/crew-model-words"
  crew_fixture "$d"
  crew_config "$d"
  printf 'model.all=two words\n' >>"$d/roster.conf"
  crew_case "a model label takes one word" 1 "$d" 'roster\.conf:[0-9]+: .*one word'

  d="$work/crew-overlay"
  crew_fixture "$d"
  crew_config "$d"
  mkdir -p "$d/overlay/agents/skills" "$d/overlay/agents/roles"
  printf '# gauntlet\n' >"$d/overlay/agents/roles/gauntlet.md"
  {
    printf '<!-- crew-skill\nowner: gauntlet\nstacks: any\n-->\n\n# extra\n'
  } >"$d/overlay/agents/skills/extra.md"
  printf 'overlay_dir=overlay\n' >>"$d/roster.conf"
  crew_edit "$d/roster.conf" 's/^roles=.*/roles=captain builder inspector gauntlet/'
  printf 'extra=on\n' >>"$d/skills.conf"
  crew_case "the overlay supplies a role and a skill" 0 "$d" 'roster\.conf is valid'
else
  skipped "crew config validator (scripts/check-crew.sh absent)"
fi

# Layout enforcement (check-docs.sh host mode) -------------------------------
# `layout=` is the host's choice: unset means a notice, set means every listed
# path must exist and every top-level folder must be listed.
if [ -f "$root/scripts/check-docs.sh" ] && [ -f "$root/scripts/check-crew.sh" ]; then
  d="$work/layout"
  mkdir -p "$d/roleworks/scripts" "$d/src"
  cp "$root/scripts/check-docs.sh" "$root/scripts/check-crew.sh" \
    "$d/roleworks/scripts/"
  printf '# AGENTS.md\n\nFixture contract.\n' >"$d/AGENTS.md"
  printf 'crew_dir=roleworks\n' >"$d/roster.conf"

  out="$(PROJECT_ROOT="$d" bash "$d/roleworks/scripts/check-docs.sh" 2>&1)"
  rc=$?
  expect_exit "layout: an unlisted top-level folder passes when layout= is unset" 0 "$rc" "$out"
  expect_contains "layout: an unlisted folder is a notice, not a failure" \
    'notice: top-level path src/' "$out"

  printf 'crew_dir=roleworks\nlayout=src/\n' >"$d/roster.conf"
  out="$(PROJECT_ROOT="$d" bash "$d/roleworks/scripts/check-docs.sh" 2>&1)"
  rc=$?
  expect_exit "layout: a trailing slash behaves like the bare name" 0 "$rc" "$out"

  printf 'crew_dir=roleworks\nlayout=src missing-path\n' >"$d/roster.conf"
  out="$(PROJECT_ROOT="$d" bash "$d/roleworks/scripts/check-docs.sh" 2>&1)"
  rc=$?
  expect_exit "layout: a listed path that does not exist fails" 1 "$rc" "$out"
  expect_contains "layout: the failure names the missing path" 'layout lists missing path missing-path' "$out"

  printf 'crew_dir=roleworks\nlayout=src\n' >"$d/roster.conf"
  mkdir -p "$d/tests"
  out="$(PROJECT_ROOT="$d" bash "$d/roleworks/scripts/check-docs.sh" 2>&1)"
  rc=$?
  expect_exit "layout: an unlisted folder fails once layout= is set" 1 "$rc" "$out"
  expect_contains "layout: the failure names tests/" 'tests/' "$out"
else
  skipped "layout enforcement (check-docs.sh or check-crew.sh absent)"
fi


# Host extension point: scripts/verify.d/ -------------------------------------
d="$work/verifyd"
make_fixture "$d"
mkdir -p "$d/scripts/verify.d"
printf 'printf "a\\n" >>verify.d.log\n' >"$d/scripts/verify.d/10-a.sh"
printf 'printf "b\\n" >>verify.d.log\nexit 1\n' >"$d/scripts/verify.d/20-b.sh"
printf 'exit 3\n' >"$d/scripts/verify.d/30-c.sh"
out="$(cd "$d" && bash scripts/verify.sh 2>&1)"
rc=$?
expect_exit "verify.d: a failing extension check fails the run" 1 "$rc" "$out"
expect_contains "verify.d: the run names the passing check" 'verify\.d/10-a' "$out"
expect_contains "verify.d: the run names the failing check" 'verify\.d/20-b' "$out"
expect_contains "verify.d: the run names the skipped check" 'verify\.d/30-c' "$out"
if [ "$(cat "$d/verify.d.log" 2>/dev/null)" = "$(printf 'a\nb')" ]; then
  ok "verify.d: scripts run in name order"
else
  no "verify.d: scripts run in name order"
  dump "$(cat "$d/verify.d.log" 2>/dev/null)"
fi
out="$(cd "$d" && bash scripts/verify.sh --list 2>&1)"
expect_contains "verify.d: --list includes an extension check" '^verify\.d/10-a$' "$out"
out="$(cd "$d" && bash scripts/verify.sh --only verify.d/30-c 2>&1)"
rc=$?
expect_exit "verify.d: an extension check exiting 3 keeps the run green" 0 "$rc" "$out"
expect_contains "verify.d: exit 3 is counted as skipped" '    skipped' "$out"
rm -f "$d/verify.d.log"
out="$(cd "$d" && bash scripts/verify.sh --only verify.d/10-a 2>&1)"
rc=$?
expect_exit "verify.d: --only runs exactly the named check" 0 "$rc" "$out"
if [ "$(cat "$d/verify.d.log" 2>/dev/null)" = "a" ]; then
  ok "verify.d: --only runs no sibling check"
else
  no "verify.d: --only runs no sibling check"
  dump "$(cat "$d/verify.d.log" 2>/dev/null)"
fi
out="$(cd "$d" && bash scripts/verify.sh --only verify.d/99-x 2>&1)"
rc=$?
expect_exit "verify.d: an unknown extension name exits 2" 2 "$rc" "$out"

# The verdict names what a green run did not prove ----------------------------
d="$work/gaps"
make_fixture "$d"
gap_bin="$work/bin-no-gitleaks"
mkdir -p "$gap_bin"
old_ifs="$IFS"
IFS=:
for bin_dir in $PATH; do
  [ -d "$bin_dir" ] || continue
  for cmd in "$bin_dir"/*; do
    cmd_name="$(basename -- "$cmd")"
    [ "$cmd_name" = gitleaks ] && continue
    [ -x "$cmd" ] && [ ! -e "$gap_bin/$cmd_name" ] && ln -s "$cmd" "$gap_bin/$cmd_name" 2>/dev/null
  done
done
IFS="$old_ifs"
out="$(cd "$d" && PATH="$gap_bin" bash scripts/verify.sh 2>&1)"
rc=$?
expect_exit "gaps: a green run with skipped scanners still exits 0" 0 "$rc" "$out"
expect_contains "gaps: the verdict names the secrets scan as not proven" 'NOT PROVEN:.*secrets' "$out"
expect_contains "gaps: the verdict names the licenses scan as not proven" 'NOT PROVEN:.*licenses' "$out"
out="$(cd "$d" && PATH="$gap_bin" REQUIRE_SCANNERS=1 bash scripts/verify.sh 2>&1)"
rc=$?
expect_exit "gaps: REQUIRE_SCANNERS=1 fails a skipped scanner" 1 "$rc" "$out"
expect_contains "gaps: the failure names the skipped scanner" 'secrets' "$out"

# Handoff slots --------------------------------------------------------------
if [ -f "$root/scripts/check-handoff.sh" ]; then
  d="$work/handoff"
  mkdir -p "$d"
  cat >"$d/good.md" <<'REPORT'
# Test report

Verdict: FAIL

- `bash scripts/verify.sh` -- exit=1
- `pytest -q` -- Exit status: 0

Not run: the browser check (no browser on this machine)

Artifact: `.crew/tasks/login/test-report.md`
REPORT
  out="$(bash "$root/scripts/check-handoff.sh" "$d/good.md" 2>&1)"
  rc=$?
  expect_exit "handoff: a complete report passes" 0 "$rc" "$out"

  grep -v 'exit=' "$d/good.md" | grep -v 'Exit status' >"$d/no-exit.md"
  out="$(bash "$root/scripts/check-handoff.sh" "$d/no-exit.md" 2>&1)"
  rc=$?
  expect_exit "handoff: a report with no exit status fails" 1 "$rc" "$out"
  expect_contains "handoff: the failure names the command-status slot" 'command status' "$out"

  : >"$d/empty.md"
  out="$(bash "$root/scripts/check-handoff.sh" "$d/empty.md" 2>&1)"
  rc=$?
  expect_exit "handoff: an empty file fails" 1 "$rc" "$out"

  out="$(bash "$root/scripts/check-handoff.sh" 2>&1)"
  rc=$?
  expect_exit "handoff: no argument is a usage error" 2 "$rc" "$out"
else
  skipped "handoff slots (scripts/check-handoff.sh absent)"
fi

# Task attribution: a dirty host tree needs an open brief ---------------------
if [ -f "$root/scripts/check-task.sh" ]; then
  task_fixture() { # dir
    local dir="$1"
    mkdir -p "$dir/scripts" "$dir/src"
    cp "$root/scripts/check-task.sh" "$root/scripts/verify.sh" "$dir/scripts/"
    chmod +x "$dir/scripts/"*.sh
    printf '.crew/\n' >"$dir/.gitignore"
    printf 'a\n' >"$dir/src/a.txt"
    git -C "$dir" init -q -b master
    git -C "$dir" config user.email selftest@example.invalid
    git -C "$dir" config user.name selftest
    git -C "$dir" add -A
    git -C "$dir" commit -qm base
  }

  d="$work/task-gate"
  task_fixture "$d"
  out="$(cd "$d" && bash scripts/check-task.sh 2>&1)"
  rc=$?
  expect_exit "task: a clean tree passes" 0 "$rc" "$out"

  printf 'b\n' >"$d/src/a.txt"
  out="$(cd "$d" && bash scripts/check-task.sh 2>&1)"
  rc=$?
  expect_exit "task: a changed tree with no brief fails" 1 "$rc" "$out"
  expect_contains "task: the failure names the changed file" 'src/a\.txt' "$out"

  mkdir -p "$d/.crew/tasks/login"
  printf 'brief\n' >"$d/.crew/tasks/login/brief.md"
  out="$(cd "$d" && bash scripts/check-task.sh 2>&1)"
  rc=$?
  expect_exit "task: an open brief attributes the change" 0 "$rc" "$out"

  out="$(cd "$d" && CREW_MODE=host bash scripts/verify.sh --only task 2>&1)"
  rc=$?
  expect_exit "task: verify --only task runs the gate" 0 "$rc" "$out"
  expect_contains "task: verify names the check" '==> task' "$out"

  cat >"$d/.crew/tasks/login/assembly.md" <<'LOG'
| Role | Artifact | Command | Exit | Verdict |
| --- | --- | --- | --- | --- |
| Captain | `.crew/tasks/login/brief.md` | — | `n/a` | `n/a` |
| Captain | `.crew/tasks/login/review.md` | — | `n/a` | ACCEPTED |
LOG
  out="$(cd "$d" && bash scripts/check-task.sh 2>&1)"
  rc=$?
  expect_exit "task: a closed task no longer attributes a change" 1 "$rc" "$out"

  git -C "$d" checkout -- src/a.txt
  mkdir -p "$d/roleworks"
  printf 'x\n' >"$d/roleworks/notes.txt"
  out="$(cd "$d" && bash scripts/check-task.sh 2>&1)"
  rc=$?
  expect_exit "task: the crew folder is outside the gate" 0 "$rc" "$out"

  d="$work/task-nohead"
  mkdir -p "$d/scripts"
  cp "$root/scripts/check-task.sh" "$d/scripts/"
  git -C "$d" init -q -b master
  out="$(cd "$d" && bash scripts/check-task.sh 2>&1)"
  rc=$?
  expect_exit "task: no baseline commit is skipped, not failed" 3 "$rc" "$out"
else
  skipped "task attribution gate (scripts/check-task.sh absent)"
fi

# Task scratch stays git-ignored ---------------------------------------------
if [ -f "$root/.gitignore" ]; then
  d="$work/task-scratch"
  mkdir -p "$d/crew"
  cp "$root/.gitignore" "$d/crew/.gitignore"
  git -C "$d/crew" init -q -b master
  git -C "$d/crew" config user.email selftest@example.invalid
  git -C "$d/crew" config user.name selftest
  git -C "$d/crew" add -A
  git -C "$d/crew" commit -qm base
  mkdir -p "$d/crew/.crew/tasks/login"
  printf 'brief\n' >"$d/crew/.crew/tasks/login/brief.md"
  status="$(git -C "$d/crew" status --porcelain)"
  if [ -z "$status" ]; then
    ok "scratch: a task brief under .crew/ never dirties the crew folder"
  else
    no "scratch: a task brief under .crew/ never dirties the crew folder"
    dump "$status"
  fi
else
  skipped "task scratch ignore rule (.gitignore absent)"
fi

# Context budget: the always-loaded set stays inside its ceiling ---------------
if [ -f "$root/agents/templates/AGENTS.host.md" ] && [ -f "$root/CREW.md" ] &&
  [ -f "$root/docs/guardrails.md" ]; then
  scaffold="$(wc -l <"$root/agents/templates/AGENTS.host.md" | tr -d ' ')"
  if [ "$scaffold" -le 200 ]; then
    ok "budget: the host scaffold stays under 200 lines ($scaffold)"
  else
    no "budget: the host scaffold stays under 200 lines (got $scaffold)"
  fi
  # The Captain's set is these three files plus the installer's skills.conf
  # template and roster.conf; 40 of the 800 lines are reserved for roster.conf.
  # docs/context-budget.md states both.
  skills_set=0
  [ -f "$root/agents/templates/skills.host.conf" ] &&
    skills_set="$(wc -l <"$root/agents/templates/skills.host.conf" | tr -d ' ')"
  crew_set=$((scaffold + $(wc -l <"$root/CREW.md" | tr -d ' ') + $(wc -l <"$root/docs/guardrails.md" | tr -d ' ') + skills_set))
  if [ "$crew_set" -le 760 ]; then
    ok "budget: the Captain's set fits its ceiling ($crew_set + roster.conf <= 800)"
  else
    no "budget: the Captain's set fits its ceiling ($crew_set + roster.conf > 800)"
  fi
else
  skipped "context budget (contract, CREW.md or guardrails.md absent)"
fi

# End to end: hire into an empty repo, then add a source folder ---------------
if [ -f "$root/scripts/hire.sh" ] && [ -f "$root/CREW.md" ]; then
  d="$work/e2e"
  mkdir -p "$d/roleworks"
  for item in CREW.md README.md CHANGELOG.md LICENSE .gitignore scripts agents docs; do
    [ -e "$root/$item" ] || continue
    cp -R "$root/$item" "$d/roleworks/"
  done
  git -C "$d" init -q -b master
  git -C "$d" config user.email selftest@example.invalid
  git -C "$d" config user.name selftest
  git -C "$d" add -A
  git -C "$d" commit -qm base

  out="$(cd "$d" && bash roleworks/scripts/hire.sh 2>&1)"
  rc=$?
  expect_exit "e2e: hire into an empty repository" 0 "$rc" "$out"
  expect_contains "e2e: the hire validated the roster it wrote" 'roster\.conf is valid' "$out"
  expect_contains "e2e: the hire validated skills.conf" 'skills\.conf is valid' "$out"
  out="$(cd "$d" && bash scripts/verify.sh 2>&1)"
  rc=$?
  expect_exit "e2e: the hired host passes its gate" 0 "$rc" "$out"
  # Record the host's own installed files, as a host commits them, so the only
  # question left is whether anything inside the crew folder changed.
  git -C "$d" add -A
  git -C "$d" commit -qm hired
  status="$(git -C "$d/roleworks" status --porcelain)"
  if [ -z "$status" ]; then
    ok "e2e: hiring leaves the crew folder clean"
  else
    no "e2e: hiring leaves the crew folder clean"
    dump "$status"
  fi

  mkdir -p "$d/src"
  out="$(cd "$d" && bash scripts/verify.sh 2>&1)"
  rc=$?
  expect_exit "e2e: a new src/ still passes without layout=" 0 "$rc" "$out"
  expect_contains "e2e: the new folder is a notice, not a failure" 'notice: top-level path src/' "$out"

  printf 'layout=scripts src\n' >>"$d/roster.conf"
  out="$(cd "$d" && bash scripts/verify.sh 2>&1)"
  rc=$?
  expect_exit "e2e: layout= listing every folder passes" 0 "$rc" "$out"

  mkdir -p "$d/tests"
  out="$(cd "$d" && bash scripts/verify.sh 2>&1)"
  rc=$?
  expect_exit "e2e: an unlisted folder fails once layout= is set" 1 "$rc" "$out"
  expect_contains "e2e: the failure names tests/" 'tests/' "$out"

  # Record the tightened config and the new folder, so the crew folder's status
  # answers only the scratch question.
  git -C "$d" add -A
  git -C "$d" commit -qm layout
  mkdir -p "$d/.crew/tasks/t"
  printf 'brief\n' >"$d/.crew/tasks/t/brief.md"
  status="$(git -C "$d" status --porcelain)"
  if [ -z "$status" ]; then
    ok "e2e: task scratch at the host root stays git-ignored"
  else
    no "e2e: task scratch at the host root stays git-ignored"
    dump "$status"
  fi
else
  skipped "end-to-end hire (scripts/hire.sh or CREW.md absent)"
fi

printf '\nselftest: %d passed, %d failed, %d skipped.\n' "$pass" "$fail" "$skip"
[ "$fail" -eq 0 ]
