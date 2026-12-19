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
    "$root/scripts/check-scope.sh" "$root/scripts/check-secrets-history.sh" \
    "$root/scripts/check-history.sh" "$root/scripts/check-size.sh" \
    "$root/scripts/check-delegation.sh" "$dir/scripts/"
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

# Crew infrastructure is outside scope, resolved through check-crew.sh --print,
# and printed under ignored: rather than dropped silently.
d="$work/scope-crew"
make_fixture "$d"
cp "$root/scripts/check-crew.sh" "$d/scripts/" 2>/dev/null || true
mkdir -p "$d/src" "$d/roleworks" "$d/crew-local" "$d/.crew/tasks/t"
printf 'a\n' >"$d/src/a.txt"
git -C "$d" add -A && git -C "$d" commit -qm base
printf 'b\n' >"$d/src/b.txt"
printf 'x\n' >"$d/roleworks/notes.txt"
printf 'y\n' >"$d/crew-local/notes.txt"
printf 'brief\n' >"$d/.crew/tasks/t/brief.md"
out="$(cd "$d" && bash scripts/check-scope.sh src/ 2>&1)"
rc=$?
expect_exit "scope: untracked crew folder, overlay and scratch do not fail scope" 0 "$rc" "$out"
expect_contains "scope: excluded infrastructure is named" 'ignored:.*' "$out"
expect_contains "scope: the ignored note names the crew path" 'roleworks/notes\.txt' "$out"
printf 'm\n' >"$d/outside.txt"
out="$(cd "$d" && bash scripts/check-scope.sh src/ 2>&1)"
rc=$?
expect_exit "scope: an unrelated product file still fails with crew paths present" 1 "$rc" "$out"
expect_contains "scope: the product failure names the file" 'outside\.txt' "$out"

# A custom crew_dir/overlay_dir is read from the config, not hard-coded.
d="$work/scope-custom"
make_fixture "$d"
cp "$root/scripts/check-crew.sh" "$d/scripts/"
printf 'crew_dir=mycrew\noverlay_dir=myoverlay\n' >"$d/roster.conf"
printf 'handoff=on\n' >"$d/skills.conf"
mkdir -p "$d/src" "$d/mycrew" "$d/myoverlay"
printf 'a\n' >"$d/src/a.txt"
git -C "$d" add -A && git -C "$d" commit -qm base
printf 'b\n' >"$d/src/b.txt"
printf 'x\n' >"$d/mycrew/notes.txt"
printf 'y\n' >"$d/myoverlay/notes.txt"
out="$(cd "$d" && bash scripts/check-scope.sh src/ 2>&1)"
rc=$?
expect_exit "scope: a configured crew folder and overlay are excluded" 0 "$rc" "$out"
expect_contains "scope: the configured ignored path is named" 'mycrew/notes\.txt' "$out"

# Scope from product_paths and loud SCOPE WARNING (Workstream 7b) -------------
d="$work/scope-config"
make_fixture "$d"
cp "$root/scripts/check-crew.sh" "$d/scripts/"
mkdir -p "$d/src"
printf 'roles=captain builder inspector\nproduct_paths=src/\n' >"$d/roster.conf"
printf 'a\n' >"$d/src/a.txt"
git -C "$d" add -A && git -C "$d" commit -qm base
printf 'b\n' >"$d/src/b.txt"
out="$(cd "$d" && CREW_MODE=host bash scripts/verify.sh --only scope 2>&1)"
rc=$?
expect_exit "scope: product_paths= is used when SCOPE_PATHS is unset" 0 "$rc" "$out"
expect_contains "scope: the output names product_paths as the source" \
  'scope paths from product_paths' "$out"
printf 'x\n' >"$d/outside.txt"
out="$(cd "$d" && CREW_MODE=host bash scripts/verify.sh --only scope 2>&1)"
rc=$?
expect_exit "scope: product_paths= still fails an outside file" 1 "$rc" "$out"

d="$work/scope-warning"
make_fixture "$d"
out="$(cd "$d" && CREW_MODE=host bash scripts/verify.sh 2>&1)"
rc=$?
expect_exit "scope: a host verify with no paths still passes" 0 "$rc" "$out"
expect_contains "scope: host mode warns loudly when no paths are set" \
  'SCOPE WARNING: no SCOPE_PATHS or product_paths=' "$out"

# Generated README guardrail summary matches the registry --------------------
if [ -f "$root/scripts/gen-guardrail-summary.sh" ]; then
  gd="$work/guardrail-gen"
  mkdir -p "$gd/scripts" "$gd/docs"
  cp "$root/scripts/gen-guardrail-summary.sh" "$gd/scripts/"
  cp "$root/docs/guardrails.md" "$gd/docs/"
  cp "$root/README.md" "$gd/"
  out="$(cd "$gd" && bash scripts/gen-guardrail-summary.sh --check 2>&1)"
  rc=$?
  expect_exit "guardrails: README summary matches the registry" 0 "$rc" "$out"
  printf '\n- **Fresh unlisted rule.** — *Enforced by test.*\n' >>"$gd/docs/guardrails.md"
  out="$(cd "$gd" && bash scripts/gen-guardrail-summary.sh --check 2>&1)"
  rc=$?
  expect_exit "guardrails: a stale README summary fails the check" 1 "$rc" "$out"
  expect_contains "guardrails: the stale failure says to regenerate" \
    'run scripts/gen-guardrail-summary.sh --write' "$out"
else
  no "guardrails: the summary generator ships"
fi

# Ownership and risk config (Workstream 8a/8c) ------------------------------
if [ -f "$root/scripts/check-ownership.sh" ] && [ -f "$root/agents/templates/CODEOWNERS.host" ]; then
  d="$work/ownership"
  make_fixture "$d"
  cp "$root/scripts/check-ownership.sh" "$d/scripts/"
  mkdir -p "$d/.github"
  cp "$root/agents/templates/CODEOWNERS.host" "$d/.github/CODEOWNERS"
  out="$(cd "$d" && bash scripts/check-ownership.sh 2>&1)"
  rc=$?
  expect_exit "ownership: the template covers required paths" 0 "$rc" "$out"
  printf '/scripts/ @org\n' >"$d/.github/CODEOWNERS"
  out="$(cd "$d" && bash scripts/check-ownership.sh 2>&1)"
  rc=$?
  expect_exit "ownership: an incomplete CODEOWNERS fails" 1 "$rc" "$out"
  expect_contains "ownership: the failure names a required path" \
    'required path roster.conf' "$out"
  rm -f "$d/.github/CODEOWNERS"
  out="$(cd "$d" && bash scripts/check-ownership.sh 2>&1)"
  rc=$?
  expect_exit "ownership: an explicit run with no CODEOWNERS fails" 1 "$rc" "$out"
else
  no "ownership: check-ownership.sh and CODEOWNERS template ship"
fi

d="$work/risk-config"
make_fixture "$d"
cp "$root/scripts/check-crew.sh" "$d/scripts/"
mkdir -p "$d/roleworks/agents/roles"
for role in captain builder inspector; do printf '# %s\n' "$role" >"$d/roleworks/agents/roles/$role.md"; done
: >"$d/skills.conf"
printf 'crew_dir=roleworks\nroles=captain builder inspector\nreview_by_risk=on\nhigh_risk_paths=src/auth/\n' >"$d/roster.conf"
out="$(cd "$d" && bash scripts/check-crew.sh 2>&1)"
rc=$?
expect_exit "crew: review_by_risk and high_risk_paths validate" 0 "$rc" "$out"
printf 'crew_dir=roleworks\nroles=captain builder inspector\nreview_by_risk=maybe\n' >"$d/roster.conf"
out="$(cd "$d" && bash scripts/check-crew.sh 2>&1)"
rc=$?
expect_exit "crew: an invalid review_by_risk fails validation" 1 "$rc" "$out"

# Stop hook: exit 2 feedback with the three-attempt cap (Workstream 8b) ------
if [ -f "$root/scripts/stop-hook.sh" ]; then
  d="$work/stop-hook"
  make_fixture "$d"
  cp "$root/scripts/stop-hook.sh" "$d/scripts/"
  cat >"$d/scripts/fail-verify.sh" <<'STUB'
#!/usr/bin/env bash
printf 'stub verify failure\n'
exit 1
STUB
  cat >"$d/scripts/ok-verify.sh" <<'STUB'
#!/usr/bin/env bash
exit 0
STUB
  out="$(cd "$d" && STOP_HOOK_STATE="$d/.crew/attempts" VERIFY_SH="$d/scripts/fail-verify.sh" bash scripts/stop-hook.sh 2>&1)"
  rc=$?
  expect_exit "stop-hook: first failure feeds back with exit 2" 2 "$rc" "$out"
  expect_contains "stop-hook: the failure output is on stderr" 'stub verify failure' "$out"
  out="$(cd "$d" && STOP_HOOK_STATE="$d/.crew/attempts" VERIFY_SH="$d/scripts/fail-verify.sh" bash scripts/stop-hook.sh 2>&1)"
  rc=$?
  expect_exit "stop-hook: second failure feeds back with exit 2" 2 "$rc" "$out"
  out="$(cd "$d" && STOP_HOOK_STATE="$d/.crew/attempts" VERIFY_SH="$d/scripts/fail-verify.sh" bash scripts/stop-hook.sh 2>&1)"
  rc=$?
  expect_exit "stop-hook: third failure escalates and allows the stop" 0 "$rc" "$out"
  expect_contains "stop-hook: escalation names the three-attempt cap" 'after 3 attempts' "$out"
  if [ ! -e "$d/.crew/attempts" ]; then
    ok "stop-hook: escalation clears the attempt counter"
  else
    no "stop-hook: escalation clears the attempt counter"
  fi
  out="$(cd "$d" && STOP_HOOK_STATE="$d/.crew/attempts" VERIFY_SH="$d/scripts/ok-verify.sh" bash scripts/stop-hook.sh 2>&1)"
  rc=$?
  expect_exit "stop-hook: a passing verify exits 0" 0 "$rc" "$out"
else
  no "stop-hook: scripts/stop-hook.sh ships"
fi

# Delegation check (Workstream 9) --------------------------------------------
d="$work/delegation"
make_fixture "$d"
cp "$root/scripts/check-crew.sh" "$d/scripts/"
mkdir -p "$d/.crew/tasks/t" "$d/roleworks/agents/roles"
for role in captain builder inspector; do printf '# %s\n' "$role" >"$d/roleworks/agents/roles/$role.md"; done
: >"$d/skills.conf"
printf 'crew_dir=roleworks\nroles=captain builder inspector\ndelegate.builder=on\nmax_workers=3\n' >"$d/roster.conf"
cat >"$d/.crew/tasks/t/build-report.md" <<'REPORT'
# Build report — t

## Workers

| Worker | Scope | Status | Evidence |
| --- | --- | --- | --- |
| w1 | src/a.ts | Passed | `npm test` — exit=0 |
| w2 | src/b.ts | Passed | `npm test` — exit=0 |
REPORT
out="$(cd "$d" && CREW_MODE=host bash scripts/verify.sh --only delegation 2>&1)"
rc=$?
expect_exit "delegation: two workers on disjoint scopes pass" 0 "$rc" "$out"
sed 's/| src\/b.ts |/| src\/a.ts |/' "$d/.crew/tasks/t/build-report.md" >"$d/.crew/tasks/t/overlap.md"
mv "$d/.crew/tasks/t/overlap.md" "$d/.crew/tasks/t/build-report.md"
out="$(cd "$d" && CREW_MODE=host bash scripts/verify.sh --only delegation 2>&1)"
rc=$?
expect_exit "delegation: overlapping writer scopes fail" 1 "$rc" "$out"
expect_contains "delegation: the overlap failure names the scopes" 'scopes overlap' "$out"
sed 's/| w2 | src\/a.ts | Passed | `npm test` — exit=0 |/| w2 | src\/b.ts | Passed | - |/' \
  "$d/.crew/tasks/t/build-report.md" >"$d/.crew/tasks/t/noev.md"
mv "$d/.crew/tasks/t/noev.md" "$d/.crew/tasks/t/build-report.md"
out="$(cd "$d" && CREW_MODE=host bash scripts/verify.sh --only delegation 2>&1)"
rc=$?
expect_exit "delegation: a worker row with no evidence fails" 1 "$rc" "$out"
expect_contains "delegation: the failure names the missing evidence" 'has no evidence' "$out"
printf 'crew_dir=roleworks\nroles=captain builder inspector\ndelegate.builder=off\n' >"$d/roster.conf"
out="$(cd "$d" && CREW_MODE=host bash scripts/verify.sh --only delegation 2>&1)"
rc=$?
expect_exit "delegation: worker rows with delegation off fail" 1 "$rc" "$out"
expect_contains "delegation: the failure names delegate.builder off" 'delegate.builder is off' "$out"
printf 'crew_dir=roleworks\nroles=captain builder inspector\ndelegate.builder=on\n' >"$d/roster.conf"
cat >"$d/.crew/tasks/t/report.md" <<'REPORT'
# Report — t

## Workers

| Worker | Scope | Status | Evidence |
| --- | --- | --- | --- |
| w1 | brief planning | Passed | exit=0 |
REPORT
out="$(cd "$d" && CREW_MODE=host bash scripts/verify.sh --only delegation 2>&1)"
rc=$?
expect_exit "delegation: Captain rows are rejected as ineligible" 1 "$rc" "$out"
expect_contains "delegation: the Captain ineligibility is named" 'captain may not delegate' "$out"
printf 'crew_dir=roleworks\nroles=captain builder inspector\ndelegate.captain=on\n' >"$d/roster.conf"
out="$(cd "$d" && bash scripts/check-crew.sh 2>&1)"
rc=$?
expect_exit "crew: delegate.captain fails validation" 1 "$rc" "$out"
printf 'crew_dir=roleworks\nroles=captain builder inspector\nmax_workers=4\n' >"$d/roster.conf"
out="$(cd "$d" && bash scripts/check-crew.sh 2>&1)"
rc=$?
expect_exit "crew: max_workers above 3 fails validation" 1 "$rc" "$out"
expect_contains "crew: the max_workers failure names the ceiling" 'ceiling of 3' "$out"
d="$work/delegation-skip"
make_fixture "$d"
out="$(cd "$d" && bash scripts/check-delegation.sh 2>&1)"
rc=$?
expect_exit "delegation: no scratch is skipped, not failed" 3 "$rc" "$out"

# Commit-history trailer check (Workstream 3) -------------------------------
d="$work/hist-trailer"
make_fixture "$d"
cp "$root/scripts/check-crew.sh" "$d/scripts/"
mkdir -p "$d/src" "$d/docs"
printf 'roles=captain builder inspector\nproduct_paths=src/\nrequire_task_trailer=on\n' >"$d/roster.conf"
printf 'a\n' >"$d/src/a.txt"
git -C "$d" add -A && git -C "$d" commit -qm base
git -C "$d" branch -M master
base_sha="$(git -C "$d" rev-parse HEAD)"
printf 'b\n' >"$d/src/b.txt"
git -C "$d" add -A && git -C "$d" commit -qm 'feat: no trailer'
out="$(cd "$d" && bash scripts/check-history.sh --base "$base_sha" 2>&1)"
rc=$?
expect_exit "history: a product commit without a trailer fails in on mode" 1 "$rc" "$out"
expect_contains "history: the missing-trailer failure names the commit" 'FAIL: commit .*touches product paths' "$out"
out="$(cd "$d" && CREW_MODE=host HISTORY_BASE="$base_sha" bash scripts/verify.sh --only history 2>&1)"
rc=$?
expect_exit "history: verify wires the check and fails without a trailer" 1 "$rc" "$out"
base_sha="$(git -C "$d" rev-parse HEAD)"
printf 'c\n' >"$d/src/c.txt"
git -C "$d" add -A && git -C "$d" commit -qm $'feat: with trailer\n\nCrew-Task: t1'
out="$(cd "$d" && bash scripts/check-history.sh --base "$base_sha" 2>&1)"
rc=$?
expect_exit "history: a product commit with a trailer passes" 0 "$rc" "$out"
printf 'doc\n' >"$d/docs/notes.md"
git -C "$d" add -A && git -C "$d" commit -qm 'docs: notes only'
out="$(cd "$d" && bash scripts/check-history.sh --base "$base_sha" 2>&1)"
rc=$?
expect_exit "history: a docs-only commit passes without a trailer" 0 "$rc" "$out"
printf 'roles=captain builder inspector\nproduct_paths=src/\nrequire_task_trailer=warn\n' >"$d/roster.conf"
printf 'd\n' >"$d/src/d.txt"
git -C "$d" add -A && git -C "$d" commit -qm 'feat: warning only'
out="$(cd "$d" && bash scripts/check-history.sh --base "$base_sha" 2>&1)"
rc=$?
expect_exit "history: warn mode passes a missing trailer" 0 "$rc" "$out"
expect_contains "history: warn mode still reports the missing trailer" 'WARNING: commit' "$out"
printf 'roles=captain builder inspector\nrequire_task_trailer=on\n' >"$d/roster.conf"
out="$(cd "$d" && bash scripts/check-history.sh --base "$base_sha" 2>&1)"
rc=$?
expect_exit "history: no product_paths skips as NOT PROVEN" 3 "$rc" "$out"
expect_contains "history: the skip says NOT PROVEN" 'NOT PROVEN' "$out"
printf 'roles=captain builder inspector\nproduct_paths=src/\nrequire_task_trailer=on\n' >"$d/roster.conf"
printf 'squash\n' >"$d/src/e.txt"
git -C "$d" add -A && git -C "$d" commit -qm 'squash: body fallback'
printf 'PR\n\nCrew-Task: t2\n' >"$work/pr-body.md"
out="$(cd "$d" && PR_TITLE='squash: body fallback' PR_BODY_FILE="$work/pr-body.md" bash scripts/check-history.sh --base "$base_sha" 2>&1)"
rc=$?
expect_exit "history: PR title/body fallback passes a squash merge" 0 "$rc" "$out"
printf 'roles=captain builder inspector\nrequire_task_trailer=bogus\n' >"$d/roster.conf"
out="$(cd "$d" && bash scripts/check-crew.sh 2>&1)"
rc=$?
expect_exit "crew: an invalid require_task_trailer fails validation" 1 "$rc" "$out"

# Task size limit (Workstream 4) ---------------------------------------------
d="$work/size-limit"
make_fixture "$d"
cp "$root/scripts/check-crew.sh" "$d/scripts/"
mkdir -p "$d/src" "$d/.crew/tasks/small1"
printf 'roles=captain builder inspector\nsmall_diff_limit=5\n' >"$d/roster.conf"
printf 'a\n' >"$d/src/a.txt"
git -C "$d" add -A && git -C "$d" commit -qm base
size_base="$(git -C "$d" rev-parse HEAD)"
printf 'a\nb\nc\nd\ne\nf\ng\nh\n' >"$d/src/a.txt"
printf 'Size: small\n\n- Baseline: commit `%s`, clean tree.\n' "$size_base" >"$d/.crew/tasks/small1/brief.md"
out="$(cd "$d" && CREW_MODE=host bash scripts/verify.sh --only size 2>&1)"
rc=$?
expect_exit "size: a small task over the diff limit fails" 1 "$rc" "$out"
expect_contains "size: the failure names the task and limit" 'small1.*small_diff_limit=5' "$out"
printf 'a\nchange\n' >"$d/src/a.txt"
out="$(cd "$d" && CREW_MODE=host bash scripts/verify.sh --only size 2>&1)"
rc=$?
expect_exit "size: a small task within the limit passes" 0 "$rc" "$out"
printf 'Size: standard\n\n- Baseline: commit `%s`, clean tree.\n' "$size_base" >"$d/.crew/tasks/small1/brief.md"
printf 'a\nb\nc\nd\ne\nf\ng\nh\n' >"$d/src/a.txt"
out="$(cd "$d" && CREW_MODE=host bash scripts/verify.sh --only size 2>&1)"
rc=$?
expect_exit "size: a standard task is not limited" 0 "$rc" "$out"
printf 'roles=captain builder inspector\nsmall_diff_limit=0\n' >"$d/roster.conf"
out="$(cd "$d" && bash scripts/check-crew.sh 2>&1)"
rc=$?
expect_exit "crew: a non-positive small_diff_limit fails validation" 1 "$rc" "$out"

# Compact handoff template validates as a report
if [ -f "$root/agents/prompts/handoff.md" ]; then
  out="$(cd "$work" && bash "$root/scripts/check-handoff.sh" "$root/agents/prompts/handoff.md" 2>&1)"
  rc=$?
  expect_exit "handoff: the compact minimal-crew template carries all four slots" 0 "$rc" "$out"
else
  no "handoff: the compact minimal-crew template ships"
fi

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

  # commit-msg hook (opt-in): adds the trailer only from the single open brief.
  d="$work/commit-msg-hook"
  make_fixture "$d"
  cp "$root/scripts/install-hooks.sh" "$d/scripts/"
  git -C "$d" add -A >/dev/null 2>&1
  git -C "$d" commit -qm base >/dev/null 2>&1
  (cd "$d" && bash scripts/install-hooks.sh --commit-msg >/dev/null 2>&1)
  out="$(cd "$d" && bash scripts/install-hooks.sh --commit-msg 2>&1)"
  rc=$?
  expect_exit "commit-msg hook install is idempotent" 0 "$rc" "$out"
  mkdir -p "$d/.crew/tasks/t1"
  printf 'brief\n' >"$d/.crew/tasks/t1/brief.md"
  printf 'x\n' >"$d/change.txt"
  git -C "$d" add -A >/dev/null 2>&1
  git -C "$d" commit -qm 'feat: with hook' >/dev/null 2>&1
  msg="$(git -C "$d" log -1 --format=%B)"
  expect_contains "commit-msg hook adds the open brief's task id" '^Crew-Task: t1$' "$msg"
  rm -rf "$d/.crew/tasks/t1"
  printf 'y\n' >"$d/change.txt"
  git -C "$d" add -A >/dev/null 2>&1
  git -C "$d" commit -qm 'feat: no open brief' >/dev/null 2>&1
  msg="$(git -C "$d" log -1 --format=%B)"
  expect_not_contains "commit-msg hook invents no task id without an open brief" 'Crew-Task:' "$msg"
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
    if [ -d "$root/agents/templates/ci" ]; then
      cp -R "$root/agents/templates/ci" "$d/$name/agents/templates/"
    fi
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
  # Minimal crew: opt-in only, three roles, Inspector floor intact.
  fresh_out="$out"
  dm="$work/hire-minimal"
  mkdir -p "$dm"
  hire_fixture "$dm"
  out="$(cd "$dm" && bash crew/scripts/hire.sh --crew minimal 2>&1)"
  rc=$?
  expect_exit "hire: --crew minimal installs the minimal roster" 0 "$rc" "$out"
  expect_contains "hire: minimal writes captain builder inspector only" \
    '^roles=captain builder inspector$' "$(cat "$dm/roster.conf" 2>/dev/null)"
  expect_contains "hire: minimal keeps the small_diff_limit comment" \
    'small_diff_limit=' "$(cat "$dm/roster.conf" 2>/dev/null)"
  dm2="$work/hire-bad-crew"
  mkdir -p "$dm2"
  hire_fixture "$dm2"
  out="$(cd "$dm2" && bash crew/scripts/hire.sh --crew tiny 2>&1)"
  rc=$?
  expect_exit "hire: an unknown --crew preset is a usage error" 2 "$rc" "$out"
  dp="$work/hire-paths"
  mkdir -p "$dp"
  hire_fixture "$dp"
  out="$(cd "$dp" && bash crew/scripts/hire.sh --product-paths 'src/ tests/' 2>&1)"
  rc=$?
  expect_exit "hire: --product-paths installs the roster" 0 "$rc" "$out"
  expect_contains "hire: --product-paths writes product_paths uncommented" \
    '^product_paths=src/ tests/$' "$(cat "$dp/roster.conf" 2>/dev/null)"
  dp2="$work/hire-paths-bad"
  mkdir -p "$dp2"
  hire_fixture "$dp2"
  out="$(cd "$dp2" && bash crew/scripts/hire.sh --product-paths '/etc' 2>&1)"
  rc=$?
  expect_exit "hire: an absolute --product-paths value is refused" 2 "$rc" "$out"
  if [ ! -e "$dp2/roster.conf" ]; then
    ok "hire: the refused product-paths run writes nothing"
  else
    no "hire: the refused product-paths run writes nothing"
  fi
  out="$fresh_out"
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
  # Closeout, fresh sessions and the handoff fallback in the hired contract.
  expect_contains "hire: the contract requires the Captain closeout report" \
    'report\.md' "$hired"
  expect_contains "hire: the contract names the closeout check" \
    'check-closeout\.sh' "$hired"
  expect_contains "hire: the contract states the closeout check can skip" \
    'NOT PROVEN' "$hired"
  expect_contains "hire: the contract marks Inspector/Sentinel/Scout fresh" \
    'fresh session' "$hired"
  expect_contains "hire: the contract names handoff fallback files" \
    'handoffs/<NN>-<role>\.md' "$hired"
  expect_contains "hire: the contract prints the incomplete banner" \
    '\[crew\] INCOMPLETE' "$hired"
  expect_contains "hire: the contract requires Pending handoffs: none" \
    'Pending handoffs: none' "$hired"
  expect_contains "hire: the contract names the closeout export path" \
    'docs/reports/' "$hired"
  expect_contains "hire: the contract documents mid-task targeted checks" \
    'verify\.sh --only test' "$hired"
  expect_not_contains "hire: no old all-enabled-roles Skills wording" \
    'every enabled role|all enabled roles' \
    "$(cat "$hired" "$root/agents/prompts/task-brief.md" "$root/agents/roles/captain.md" 2>/dev/null)"
  expect_contains "hire: the brief lists only assigned roles in Skills" \
    'only roles assigned to this task' "$(cat "$root/agents/roles/captain.md" 2>/dev/null)"
  expect_contains "hire: the brief assigns Scout by default for user-facing changes" \
    'Scout by default' "$(cat "$root/agents/prompts/task-brief.md" 2>/dev/null)"
  expect_contains "hire: the sentinel report template ships" \
    'Risk table' "$(cat "$root/agents/prompts/sentinel-report.md" 2>/dev/null)"
  if [ -f "$root/agents/prompts/captain-report.md" ] &&
    [ -f "$root/agents/prompts/session-handoff.md" ]; then
    ok "hire: the closeout report and session handoff templates ship"
  else
    no "hire: the closeout report and session handoff templates ship"
  fi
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
  expect_contains "hire: prints the manual CI step when --with-ci is absent" \
    'with-ci github|gitlab' "$out"
  if [ ! -e "$d/.github" ] && [ ! -e "$d/.gitlab-ci.yml" ]; then
    ok "hire: writes nothing CI-related without --with-ci"
  else
    no "hire: writes nothing CI-related without --with-ci"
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

  d="$work/hire-ci-github"
  mkdir -p "$d"
  hire_fixture "$d"
  out="$(cd "$d" && bash crew/scripts/hire.sh --dry-run --with-ci github 2>&1)"
  rc=$?
  expect_exit "hire: --with-ci github dry run succeeds" 0 "$rc" "$out"
  expect_contains "hire: --with-ci dry run lists the exact CI path" \
    '\.github/workflows/verify\.yml' "$out"
  if [ ! -e "$d/.github" ]; then
    ok "hire: --with-ci dry run writes no CI file"
  else
    no "hire: --with-ci dry run writes no CI file"
  fi
  out="$(cd "$d" && bash crew/scripts/hire.sh --with-ci github 2>&1)"
  rc=$?
  expect_exit "hire: --with-ci github installs the adapter" 0 "$rc" "$out"
  expect_contains "hire: writes the GitHub workflow at the provider path" \
    '^name: verify$' "$(cat "$d/.github/workflows/verify.yml" 2>/dev/null)"
  expect_contains "hire: the GitHub template pins checkout to a SHA" \
    'actions/checkout@[0-9a-f]{40}' "$(cat "$d/.github/workflows/verify.yml" 2>/dev/null)"
  expect_contains "hire: the GitHub template runs verify with strict scanners" \
    "REQUIRE_SCANNERS: '1'" "$(cat "$d/.github/workflows/verify.yml" 2>/dev/null)"
  expect_contains "hire: the GitHub template calls the scanner installer" \
    'install-scanners\.sh' "$(cat "$d/.github/workflows/verify.yml" 2>/dev/null)"
  out="$(cd "$d" && bash crew/scripts/hire.sh --with-ci github 2>&1)"
  rc=$?
  expect_exit "hire: a second --with-ci run is idempotent" 0 "$rc" "$out"
  expect_contains "hire: an identical CI file is reported as keep" \
    'keep    \.github/workflows/verify\.yml' "$out"
  printf '# my own workflow\n' >"$d/.github/workflows/verify.yml"
  out="$(cd "$d" && bash crew/scripts/hire.sh --with-ci github 2>&1)"
  rc=$?
  expect_exit "hire: a different existing CI file is refused" 1 "$rc" "$out"
  expect_contains "hire: the CI refusal names the file" \
    'differs from the template' "$out"
  expect_contains "hire: the CI refusal leaves the file alone" \
    '^# my own workflow$' "$(cat "$d/.github/workflows/verify.yml" 2>/dev/null)"

  d="$work/hire-ci-refused"
  mkdir -p "$d/.github/workflows"
  hire_fixture "$d"
  printf '# my own workflow\n' >"$d/.github/workflows/verify.yml"
  out="$(cd "$d" && bash crew/scripts/hire.sh --with-ci github 2>&1)"
  rc=$?
  expect_exit "hire: a differing CI file is refused before any write" 1 "$rc" "$out"
  if [ ! -e "$d/roster.conf" ] && [ ! -e "$d/AGENTS.md" ] && [ ! -e "$d/.gitignore" ]; then
    ok "hire: the CI refusal writes nothing else"
  else
    no "hire: the CI refusal writes nothing else"
  fi

  d="$work/hire-ci-gitlab"
  mkdir -p "$d"
  hire_fixture "$d"
  out="$(cd "$d" && bash crew/scripts/hire.sh --with-ci gitlab 2>&1)"
  rc=$?
  expect_exit "hire: --with-ci gitlab installs the adapter" 0 "$rc" "$out"
  expect_contains "hire: writes the GitLab config at the repository root" \
    '^verify:$' "$(cat "$d/.gitlab-ci.yml" 2>/dev/null)"
  out="$(cd "$d" && bash crew/scripts/hire.sh --with-ci azure 2>&1)"
  rc=$?
  expect_exit "hire: an unknown --with-ci provider is a usage error" 2 "$rc" "$out"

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
  if [ -f "$root/agents/prompts/README.md" ]; then
    prompts_catalog="$(cat "$root/agents/prompts/README.md" 2>/dev/null)"
    expect_contains "docs: prompts catalog lists the captain report" \
      'captain-report\.md' "$prompts_catalog"
    expect_contains "docs: prompts catalog lists the sentinel report" \
      'sentinel-report\.md' "$prompts_catalog"
    expect_contains "docs: prompts catalog lists the session handoff" \
      'session-handoff\.md' "$prompts_catalog"
  else
    no "docs: prompts catalog exists"
  fi
  if [ -f "$root/docs/decisions/0001-record-decisions.md" ]; then
    adr_index="$(cat "$root/docs/decisions/0001-record-decisions.md" 2>/dev/null)"
    expect_contains "docs: the ADR index lists 0014" '\| 0014 \|' "$adr_index"
    expect_contains "docs: the ADR index lists 0015" '\| 0015 \|' "$adr_index"
  else
    no "docs: ADR index exists"
  fi
  if [ -f "$root/docs/context-budget.md" ]; then
    budget_doc="$(cat "$root/docs/context-budget.md" 2>/dev/null)"
    expect_contains "docs: context budget records the measured scaffold count" \
      'AGENTS\.md` \(227\)' "$budget_doc"
    expect_contains "docs: context budget records the raised ceiling" '920' "$budget_doc"
    expect_contains "docs: context budget records the raised scaffold ceiling" \
      '240 lines' "$budget_doc"
  else
    no "docs: context budget exists"
  fi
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
expect_contains "gaps: a skipped scanner is reported as skipped (tool missing)" \
  'skipped \(tool missing\)' "$out"
expect_contains "gaps: the scanner summary counts passed, skipped and failed" \
  'scanners: 0 passed, 3 skipped \(tool missing\), 0 failed\.' "$out"
expect_contains "gaps: the warning names the skipped console scanner" \
  'SCANNER WARNING:.*secrets-history' "$out"
expect_contains "gaps: the warning names the next minor release" \
  'next minor release' "$out"
out="$(cd "$d" && PATH="$gap_bin" REQUIRE_SCANNERS=1 bash scripts/verify.sh 2>&1)"
rc=$?
expect_exit "gaps: REQUIRE_SCANNERS=1 fails a skipped scanner" 1 "$rc" "$out"
expect_contains "gaps: the failure names the skipped scanner" 'secrets' "$out"
expect_contains "gaps: REQUIRE_SCANNERS=1 fails a skipped history scanner" \
  'secrets-history scanner could not run' "$out"

# History secret scan --------------------------------------------------------
if [ -f "$root/scripts/check-secrets-history.sh" ]; then
  d="$work/history"
  make_fixture "$d"
  mkdir -p "$d/src"
  printf 'x\n' >"$d/src/a.txt"
  git -C "$d" add -A && git -C "$d" commit -qm base

  find_bin="$work/bin-gitleaks-finding"
  mkdir -p "$find_bin"
  cat >"$find_bin/gitleaks" <<'STUB'
#!/usr/bin/env bash
if [ "$1" = "git" ] && [ "$2" = "--help" ]; then exit 0; fi
if [ "$1" = "git" ]; then
  printf 'gitleaks: secret found in history\n'
  exit 1
fi
exit 0
STUB
  chmod +x "$find_bin/gitleaks"
  clean_bin="$work/bin-gitleaks-clean"
  mkdir -p "$clean_bin"
  cat >"$clean_bin/gitleaks" <<'STUB'
#!/usr/bin/env bash
exit 0
STUB
  chmod +x "$clean_bin/gitleaks"

  out="$(cd "$d" && PATH="$clean_bin:$PATH" bash scripts/check-secrets-history.sh 2>&1)"
  rc=$?
  expect_exit "history: a clean gitleaks run passes" 0 "$rc" "$out"
  out="$(cd "$d" && PATH="$find_bin:$PATH" bash scripts/check-secrets-history.sh 2>&1)"
  rc=$?
  expect_exit "history: a gitleaks finding fails the history scan" 1 "$rc" "$out"
  expect_contains "history: the finding is reported" 'secret found in history' "$out"
  out="$(cd "$d" && PATH="$find_bin:$PATH" bash scripts/verify.sh --only secrets-history 2>&1)"
  rc=$?
  expect_exit "history: verify --only secrets-history fails on a finding" 1 "$rc" "$out"
  expect_contains "history: verify reports the scanner as failed" '    failed' "$out"
  expect_contains "history: the scanner summary counts the failure" \
    'scanners: 0 passed, 0 skipped \(tool missing\), 1 failed\.' "$out"
  out="$(cd "$d" && PATH="$gap_bin" bash scripts/check-secrets-history.sh 2>&1)"
  rc=$?
  expect_exit "history: missing gitleaks is skipped with exit 3" 3 "$rc" "$out"

  nongit="$work/history-nongit"
  mkdir -p "$nongit/scripts"
  cp "$root/scripts/check-secrets-history.sh" "$nongit/scripts/"
  out="$(cd "$nongit" && env -u PROJECT_ROOT -u CREW_MODE PATH="$clean_bin:$PATH" \
    bash scripts/check-secrets-history.sh 2>&1)"
  rc=$?
  expect_exit "history: a non-git root is skipped with exit 3" 3 "$rc" "$out"
  expect_contains "history: the non-git skip says why" 'not a git worktree' "$out"
fi

# Scanner installer ----------------------------------------------------------
if [ -f "$root/scripts/install-scanners.sh" ]; then
  d="$work/installers"
  mkdir -p "$d/scripts"
  cp "$root/scripts/install-scanners.sh" "$d/scripts/"
  out="$(cd "$d" && bash scripts/install-scanners.sh --dry-run --dir "$d/tools" 2>&1)"
  rc=$?
  expect_exit "install-scanners: --dry-run succeeds" 0 "$rc" "$out"
  expect_contains "install-scanners: dry run names the pinned version" 'gitleaks 8\.30\.1' "$out"
  expect_contains "install-scanners: dry run names the target path" 'tools/gitleaks' "$out"
  expect_contains "install-scanners: dry run names the checksum source" 'checksums\.txt' "$out"
  if [ ! -e "$d/tools" ]; then
    ok "install-scanners: --dry-run writes nothing"
  else
    no "install-scanners: --dry-run writes nothing"
  fi
  out="$(cd "$d" && bash scripts/install-scanners.sh --dir "$d/tools" --bogus 2>&1)"
  rc=$?
  expect_exit "install-scanners: an unknown argument is a usage error" 2 "$rc" "$out"
  uname_bin="$work/bin-uname-plan9"
  mkdir -p "$uname_bin"
  printf '#!/usr/bin/env bash\necho Plan9\n' >"$uname_bin/uname"
  chmod +x "$uname_bin/uname"
  out="$(cd "$d" && PATH="$uname_bin:$PATH" bash scripts/install-scanners.sh --dir "$d/tools" 2>&1)"
  rc=$?
  expect_exit "install-scanners: an unsupported OS is refused" 1 "$rc" "$out"
  expect_contains "install-scanners: the unsupported refusal says why" \
    'unsupported operating system' "$out"
  if [ ! -e "$d/tools" ]; then
    ok "install-scanners: a refused install writes nothing"
  else
    no "install-scanners: a refused install writes nothing"
  fi
fi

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

  # Sentinel report: four slots, risk table and evidence rows.
  cat >"$d/sentinel-good.md" <<'REPORT'
# Sentinel report

Verdict: PASS

Session: fresh

## Risk table

| Item | Severity | Mitigation | Blocker |
| --- | --- | --- | --- |
| none | low | keep monitoring | no |

## Evidence

| Check (what it establishes) | Status | Evidence | Coverage boundary |
| --- | --- | --- | --- |
| Dependency licenses | Passed | `check-licenses.sh` — exit=0 | installed tree only |
| Secret scan | Skipped | gitleaks unavailable | history and working tree unscanned |

## Commands run

- `bash roleworks/scripts/check-handoff.sh .crew/tasks/t/sentinel-report.md` — exit=0

Not run: gitleaks (unavailable)

Artifact: `.crew/tasks/t/sentinel-report.md`
REPORT
  out="$(bash "$root/scripts/check-handoff.sh" "$d/sentinel-good.md" 2>&1)"
  rc=$?
  expect_exit "handoff: a Sentinel report with risk table and evidence passes" 0 "$rc" "$out"

  grep -v 'Not run:' "$d/sentinel-good.md" >"$d/sentinel-no-slot.md"
  out="$(bash "$root/scripts/check-handoff.sh" "$d/sentinel-no-slot.md" 2>&1)"
  rc=$?
  expect_exit "handoff: a Sentinel report missing a slot fails" 1 "$rc" "$out"

  sed 's/| Skipped |/| OK |/' "$d/sentinel-good.md" >"$d/sentinel-bad-status.md"
  out="$(bash "$root/scripts/check-handoff.sh" "$d/sentinel-bad-status.md" 2>&1)"
  rc=$?
  expect_exit "handoff: an invalid evidence status fails" 1 "$rc" "$out"
  expect_contains "handoff: the invalid status is named" 'invalid evidence status' "$out"

  sed 's/| Skipped | gitleaks unavailable |/| Skipped | - |/' "$d/sentinel-good.md" >"$d/sentinel-no-reason.md"
  out="$(bash "$root/scripts/check-handoff.sh" "$d/sentinel-no-reason.md" 2>&1)"
  rc=$?
  expect_exit "handoff: a skipped row with no reason fails" 1 "$rc" "$out"

  # Review Findings: file:line evidence and five-nit cap (Workstream 8c).
  cat >"$d/review-bad-finding.md" <<'REPORT'
# Review — t

Verdict: PASS

Command exit=0

Not run: nothing

Artifact: `.crew/tasks/t/review.md`

## Findings

1. src/app.ts — this finding has no line number
REPORT
  out="$(bash "$root/scripts/check-handoff.sh" "$d/review-bad-finding.md" 2>&1)"
  rc=$?
  expect_exit "handoff: a finding without file:line fails" 1 "$rc" "$out"
  expect_contains "handoff: the failure names the missing evidence" 'no file:line evidence' "$out"
  sed 's|src/app.ts — this finding has no line number|src/app.ts:12 — fixed evidence|' \
    "$d/review-bad-finding.md" >"$d/review-good-finding.md"
  out="$(bash "$root/scripts/check-handoff.sh" "$d/review-good-finding.md" 2>&1)"
  rc=$?
  expect_exit "handoff: a finding with file:line passes" 0 "$rc" "$out"
  cat >"$d/review-many-nits.md" <<'REPORT'
# Review — t

Verdict: PASS

Command exit=0

Not run: nothing

Artifact: `.crew/tasks/t/review.md`

## Findings

1. src/app.ts:1 — nit: one
2. src/app.ts:2 — nit: two
3. src/app.ts:3 — nit: three
4. src/app.ts:4 — nit: four
5. src/app.ts:5 — nit: five
6. src/app.ts:6 — nit: six
REPORT
  out="$(bash "$root/scripts/check-handoff.sh" "$d/review-many-nits.md" 2>&1)"
  rc=$?
  expect_exit "handoff: more than five nits fails" 1 "$rc" "$out"
  expect_contains "handoff: the nit cap failure names the cap" 'cap is five' "$out"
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

# Closeout: closing row, report.md, handoffs, export ----------------------------
if [ -f "$root/scripts/check-closeout.sh" ]; then
  closeout_fixture() { # dir
    local dir="$1"
    mkdir -p "$dir/scripts" "$dir/src"
    cp "$root/scripts/check-closeout.sh" "$root/scripts/export-report.sh" \
      "$root/scripts/verify.sh" "$dir/scripts/"
    chmod +x "$dir/scripts/"*.sh
    printf '.crew/\n' >"$dir/.gitignore"
    printf 'a\n' >"$dir/src/a.txt"
    git -C "$dir" init -q -b master
    git -C "$dir" config user.email selftest@example.invalid
    git -C "$dir" config user.name selftest
    git -C "$dir" add -A
    git -C "$dir" commit -qm base
  }
  write_closeout_report() { # dir task outcome commit [extra]
    local dir="$1" task="$2" outcome="$3" commit="$4" extra="${5:-}"
    mkdir -p "$dir/.crew/tasks/$task"
    cat >"$dir/.crew/tasks/$task/report.md" <<REPORT
# Closeout report — $task

Status line: $task — $outcome

Outcome: $outcome

Final commit: \`$commit\`

Session: same-session

$extra

## Delivered

Shipped \`src/a.txt\`.

\`\`\`bash
bash scripts/verify.sh --only test
\`\`\`

## Verified

| Check | Status | Evidence | Coverage boundary |
| --- | --- | --- | --- |
| Unit tests | Passed | \`npm test\` — exit=0 | Unit shape only |
| Browser interaction | Skipped | Browser absent | Cards unverified |

## Open evidence

Not proven: browser interaction.

## Baseline and scope

- Baseline commit: \`$commit\`.
- Original scope command: \`check-scope.sh src/\` — exit=0.
- Allow-list change: none.
- Rerun: \`check-scope.sh src/\` — exit=0 on \`$commit\`.

## Contributors

- Captain — scoped, routed and closed the work → \`.crew/tasks/$task/report.md\`

Pending handoffs: none
REPORT
  }
  write_good_review() { # dir task
    local dir="$1" task="$2"
    mkdir -p "$dir/.crew/tasks/$task"
    cat >"$dir/.crew/tasks/$task/review.md" <<REVIEW
# Review — $task

Verdict: PASS

## Commands run

- \`bash scripts/check-handoff.sh\` — exit=0

Not run: nothing

Artifact: \`.crew/tasks/$task/review.md\`
REVIEW
  }
  write_handoff() { # file role status
    local file="$1" role="$2" status="$3" dir task
    dir="$(dirname -- "$(dirname -- "$file")")"
    mkdir -p "$(dirname -- "$file")"
    cat >"$file" <<HANDOFF
Status: $status
Next role: $role
Task: \`.crew/tasks/t/\`
Inputs: \`.crew/tasks/t/brief.md\`
Artifact to write: \`.crew/tasks/t/review.md\`
Command: \`bash scripts/check-handoff.sh .crew/tasks/t/review.md\` (exit 0)

## Prompt

Perform the $role role on .crew/tasks/t/.
HANDOFF
    if [ "$status" = "cleared" ]; then
      printf 'Cleared: .crew/tasks/t/review.md — exit=0 (check-handoff: PASS)\n' >>"$file"
    fi
  }

  # No scratch at all is a skip, named under NOT PROVEN, never a pass.
  d="$work/closeout-empty"
  closeout_fixture "$d"
  out="$(cd "$d" && bash scripts/check-closeout.sh 2>&1)"
  rc=$?
  expect_exit "closeout: no task scratch is skipped with exit 3" 3 "$rc" "$out"
  expect_contains "closeout: the skip says it is not provable from a clone" 'git-ignored' "$out"
  out="$(cd "$d" && CREW_MODE=host bash scripts/verify.sh --only closeout 2>&1)"
  rc=$?
  expect_exit "closeout: verify --only closeout keeps a skip green" 0 "$rc" "$out"
  expect_contains "closeout: the skipped check is named under NOT PROVEN" 'NOT PROVEN:.*closeout' "$out"

  # An open brief with build activity and no closing row fails.
  d="$work/closeout-open"
  closeout_fixture "$d"
  base="$(git -C "$d" rev-parse HEAD)"
  mkdir -p "$d/.crew/tasks/t"
  printf '# Brief\n\n- Baseline: commit `%s`, clean tree.\n' "$base" >"$d/.crew/tasks/t/brief.md"
  printf 'Verdict: PASS\n\n- `npm test` — exit=0\n\nNot run: nothing\n\nArtifact: `.crew/tasks/t/build-report.md`\n' \
    >"$d/.crew/tasks/t/build-report.md"
  out="$(cd "$d" && bash scripts/check-closeout.sh 2>&1)"
  rc=$?
  expect_exit "closeout: activity beyond the brief with no Captain closing row fails" 1 "$rc" "$out"
  expect_contains "closeout: the failure names the missing closing row" 'no Captain closing row' "$out"

  # A clean committed worktree with review approved and no closing row still fails.
  d="$work/closeout-committed"
  closeout_fixture "$d"
  base="$(git -C "$d" rev-parse HEAD)"
  mkdir -p "$d/.crew/tasks/t"
  printf '# Brief\n\n- Baseline: commit `%s`, clean tree.\n' "$base" >"$d/.crew/tasks/t/brief.md"
  printf '\n| Role | Artifact | Command | Exit | Verdict |\n| --- | --- | --- | --- | --- |\n| Captain | `.crew/tasks/t/brief.md` | — | `n/a` | `n/a` |\n' \
    >"$d/.crew/tasks/t/assembly.md"
  write_good_review "$d" t
  printf 'b\n' >>"$d/src/a.txt"
  git -C "$d" add -A && git -C "$d" commit -qm change
  out="$(cd "$d" && bash scripts/check-closeout.sh 2>&1)"
  rc=$?
  expect_exit "closeout: committed work with an approved review and no closing row fails" 1 "$rc" "$out"

  # Closing row without report.md fails; a valid report + row passes.
  d="$work/closeout-valid"
  closeout_fixture "$d"
  base="$(git -C "$d" rev-parse HEAD)"
  mkdir -p "$d/.crew/tasks/t"
  printf '# Brief\n\n- Baseline: commit `%s`, clean tree.\n' "$base" >"$d/.crew/tasks/t/brief.md"
  cat >"$d/.crew/tasks/t/assembly.md" <<'LOG'
| Role | Artifact | Command | Exit | Verdict |
| --- | --- | --- | --- | --- |
| Captain | `.crew/tasks/t/brief.md` | — | `n/a` | `n/a` |
| Captain | `.crew/tasks/t/report.md` | `bash scripts/check-closeout.sh t` | 0 | ACCEPTED |
LOG
  write_good_review "$d" t
  out="$(cd "$d" && bash scripts/check-closeout.sh 2>&1)"
  rc=$?
  expect_exit "closeout: a closing row with missing report.md fails" 1 "$rc" "$out"
  expect_contains "closeout: the failure names the missing report" 'report\.md is missing' "$out"

  head="$(git -C "$d" rev-parse HEAD)"
  write_closeout_report "$d" t ACCEPTED "$head" ""
  out="$(cd "$d" && bash scripts/check-closeout.sh 2>&1)"
  rc=$?
  expect_exit "closeout: a valid report and closing row pass" 0 "$rc" "$out"
  out="$(cd "$d" && CREW_MODE=host bash scripts/verify.sh --only closeout 2>&1)"
  rc=$?
  expect_exit "closeout: verify --only closeout passes a closed task" 0 "$rc" "$out"

  # Report status vocabulary and Passed evidence.
  sed 's/| Passed |/| OK |/' "$d/.crew/tasks/t/report.md" >"$d/.crew/tasks/t/report.bad"
  cp "$d/.crew/tasks/t/report.md" "$d/.crew/tasks/t/report.good"
  mv "$d/.crew/tasks/t/report.bad" "$d/.crew/tasks/t/report.md"
  out="$(cd "$d" && bash scripts/check-closeout.sh t 2>&1)"
  rc=$?
  expect_exit "closeout: an invalid Verified status fails" 1 "$rc" "$out"
  sed 's/| Passed | `npm test` — exit=0 |/| Passed | looked green |/' \
    "$d/.crew/tasks/t/report.good" >"$d/.crew/tasks/t/report.md"
  out="$(cd "$d" && bash scripts/check-closeout.sh t 2>&1)"
  rc=$?
  expect_exit "closeout: a Passed row without command/exit evidence fails" 1 "$rc" "$out"
  cp "$d/.crew/tasks/t/report.good" "$d/.crew/tasks/t/report.md"

  # Pending handoffs fail; cleared handoffs pass only with a valid report.
  write_handoff "$d/.crew/tasks/t/handoffs/01-inspector.md" inspector pending
  out="$(cd "$d" && bash scripts/check-closeout.sh 2>&1)"
  rc=$?
  expect_exit "closeout: a pending handoff fails" 1 "$rc" "$out"
  expect_contains "closeout: the failure names the pending handoff" 'still pending' "$out"
  write_handoff "$d/.crew/tasks/t/handoffs/01-inspector.md" inspector cleared
  out="$(cd "$d" && bash scripts/check-closeout.sh 2>&1)"
  rc=$?
  expect_exit "closeout: a cleared handoff passes with a valid report" 0 "$rc" "$out"
  write_handoff "$d/.crew/tasks/t/handoffs/02-captain.md" captain pending
  out="$(cd "$d" && bash scripts/check-closeout.sh 2>&1)"
  rc=$?
  expect_exit "closeout: a pending captain handoff blocks closing" 1 "$rc" "$out"
  write_handoff "$d/.crew/tasks/t/handoffs/02-captain.md" captain cleared
  out="$(cd "$d" && bash scripts/check-closeout.sh 2>&1)"
  rc=$?
  expect_exit "closeout: cleared captain handoff allows closing" 0 "$rc" "$out"

  # Export parity when docs/reports/ exists.
  mkdir -p "$d/docs/reports"
  out="$(cd "$d" && bash scripts/check-closeout.sh 2>&1)"
  rc=$?
  expect_exit "closeout: a requested export that is missing fails" 1 "$rc" "$out"
  out="$(cd "$d" && bash scripts/export-report.sh t 2>&1)"
  rc=$?
  expect_exit "export: copies report.md to docs/reports/<task>.md" 0 "$rc" "$out"
  if [ -f "$d/docs/reports/t.md" ]; then
    ok "export: the durable export exists"
  else
    no "export: the durable export exists"
  fi
  out="$(cd "$d" && bash scripts/check-closeout.sh 2>&1)"
  rc=$?
  expect_exit "closeout: a matching export passes" 0 "$rc" "$out"
  printf '\ndrift\n' >>"$d/docs/reports/t.md"
  out="$(cd "$d" && bash scripts/check-closeout.sh 2>&1)"
  rc=$?
  expect_exit "closeout: a drifted export fails" 1 "$rc" "$out"

  # Outcome/review agreement and next-pass handoff.
  d="$work/closeout-changes"
  closeout_fixture "$d"
  base="$(git -C "$d" rev-parse HEAD)"
  mkdir -p "$d/.crew/tasks/t"
  printf '# Brief\n\n- Baseline: commit `%s`, clean tree.\n' "$base" >"$d/.crew/tasks/t/brief.md"
  cat >"$d/.crew/tasks/t/assembly.md" <<'LOG'
| Role | Artifact | Command | Exit | Verdict |
| --- | --- | --- | --- | --- |
| Captain | `.crew/tasks/t/brief.md` | — | `n/a` | `n/a` |
| Captain | `.crew/tasks/t/report.md` | `bash scripts/check-closeout.sh t` | 1 | CHANGES REQUESTED |
LOG
  printf 'Verdict: FAIL\n\n- `npm test` — exit=1\n\nNot run: nothing\n\nArtifact: `.crew/tasks/t/review.md`\n' \
    >"$d/.crew/tasks/t/review.md"
  write_closeout_report "$d" t 'CHANGES REQUESTED' "$base" ""
  out="$(cd "$d" && bash scripts/check-closeout.sh 2>&1)"
  rc=$?
  expect_exit "closeout: CHANGES REQUESTED with no next pass fails" 1 "$rc" "$out"
  printf '| Builder | `.crew/tasks/t/build-report.md` | `bash scripts/check-handoff.sh <report>` | 0 | PASS |\n' \
    >>"$d/.crew/tasks/t/assembly.md"
  out="$(cd "$d" && bash scripts/check-closeout.sh 2>&1)"
  rc=$?
  expect_exit "closeout: CHANGES REQUESTED with a subsequent Builder row passes" 0 "$rc" "$out"

  # BLOCKED names the human decision.
  d="$work/closeout-blocked"
  closeout_fixture "$d"
  base="$(git -C "$d" rev-parse HEAD)"
  mkdir -p "$d/.crew/tasks/t"
  printf '# Brief\n\n- Baseline: commit `%s`, clean tree.\n' "$base" >"$d/.crew/tasks/t/brief.md"
  cat >"$d/.crew/tasks/t/assembly.md" <<'LOG'
| Role | Artifact | Command | Exit | Verdict |
| --- | --- | --- | --- | --- |
| Captain | `.crew/tasks/t/brief.md` | — | `n/a` | `n/a` |
| Captain | `.crew/tasks/t/report.md` | `bash scripts/check-closeout.sh t` | 1 | BLOCKED |
LOG
  write_closeout_report "$d" t BLOCKED "$base" ""
  out="$(cd "$d" && bash scripts/check-closeout.sh 2>&1)"
  rc=$?
  expect_exit "closeout: BLOCKED without a human decision fails" 1 "$rc" "$out"
  write_closeout_report "$d" t BLOCKED "$base" "Human decision: approve the new dependency under docs/decisions/0003"
  out="$(cd "$d" && bash scripts/check-closeout.sh 2>&1)"
  rc=$?
  expect_exit "closeout: BLOCKED naming the human decision passes" 0 "$rc" "$out"

  # review.md must agree with ACCEPTED.
  d="$work/closeout-mismatch"
  closeout_fixture "$d"
  base="$(git -C "$d" rev-parse HEAD)"
  mkdir -p "$d/.crew/tasks/t"
  printf '# Brief\n\n- Baseline: commit `%s`, clean tree.\n' "$base" >"$d/.crew/tasks/t/brief.md"
  cat >"$d/.crew/tasks/t/assembly.md" <<'LOG'
| Role | Artifact | Command | Exit | Verdict |
| --- | --- | --- | --- | --- |
| Captain | `.crew/tasks/t/brief.md` | — | `n/a` | `n/a` |
| Captain | `.crew/tasks/t/report.md` | `bash scripts/check-closeout.sh t` | 0 | ACCEPTED |
LOG
  printf 'Verdict: FAIL\n\n- `npm test` — exit=1\n\nNot run: nothing\n\nArtifact: `.crew/tasks/t/review.md`\n' \
    >"$d/.crew/tasks/t/review.md"
  write_closeout_report "$d" t ACCEPTED "$base" ""
  out="$(cd "$d" && bash scripts/check-closeout.sh 2>&1)"
  rc=$?
  expect_exit "closeout: ACCEPTED without Inspector Verdict: PASS fails" 1 "$rc" "$out"
else
  skipped "closeout validator (scripts/check-closeout.sh absent)"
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
  if [ "$scaffold" -le 240 ]; then
    ok "budget: the host scaffold stays under 240 lines ($scaffold)"
  else
    no "budget: the host scaffold stays under 240 lines (got $scaffold)"
  fi
  # The Captain's set is these three files plus the installer's skills.conf
  # template and roster.conf; 40 of the 920 lines are reserved for roster.conf.
  # docs/context-budget.md states both.
  skills_set=0
  [ -f "$root/agents/templates/skills.host.conf" ] &&
    skills_set="$(wc -l <"$root/agents/templates/skills.host.conf" | tr -d ' ')"
  crew_set=$((scaffold + $(wc -l <"$root/CREW.md" | tr -d ' ') + $(wc -l <"$root/docs/guardrails.md" | tr -d ' ') + skills_set))
  if [ "$crew_set" -le 880 ]; then
    ok "budget: the Captain's set fits its ceiling ($crew_set + roster.conf <= 920)"
  else
    no "budget: the Captain's set fits its ceiling ($crew_set + roster.conf > 920)"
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

# End to end: a host task with the subagent-unavailable handoff fallback -------
if [ -f "$root/scripts/hire.sh" ] && [ -f "$root/scripts/check-closeout.sh" ] &&
  [ -f "$root/CREW.md" ]; then
  d="$work/e2e-closeout"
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
  expect_exit "e2e closeout: hire into an empty repository" 0 "$rc" "$out"
  git -C "$d" add -A
  git -C "$d" commit -qm hired
  hired_head="$(git -C "$d" rev-parse HEAD)"

  mkdir -p "$d/src"
  printf 'console.log(1)\n' >"$d/src/app.js"
  git -C "$d" add -A && git -C "$d" commit -qm 'feat: add app'
  builder_head="$(git -C "$d" rev-parse HEAD)"

  mkdir -p "$d/.crew/tasks/t"
  printf '# Brief\n\n- Baseline: commit `%s`, clean tree.\n' "$hired_head" >"$d/.crew/tasks/t/brief.md"
  cat >"$d/.crew/tasks/t/build-report.md" <<'BUILD'
# Build report — t

Verdict: PASS

Session: same-session

## Evidence

| Check (what it establishes) | Status | Evidence | Coverage boundary |
| --- | --- | --- | --- |
| App loads | Passed | `node -e 1` — exit=0 | syntax only |

## Commands run

- `node -e 1` — exit=0

Not run: browser interaction

Artifact: `.crew/tasks/t/build-report.md`
BUILD
  cat >"$d/.crew/tasks/t/assembly.md" <<'LOG'
| Role | Artifact | Command | Exit | Verdict |
| --- | --- | --- | --- | --- |
| Captain | `.crew/tasks/t/brief.md` | — | `n/a` | `n/a` |
| Builder | `.crew/tasks/t/build-report.md` | `bash roleworks/scripts/check-handoff.sh <report>` | 0 | PASS |
LOG
  write_e2e_handoff() { # file role status
    local file="$1" role="$2" status="$3"
    mkdir -p "$(dirname -- "$file")"
    cat >"$file" <<HANDOFF
Status: $status
Next role: $role
Task: \`.crew/tasks/t/\`
Inputs: \`.crew/tasks/t/brief.md\`, \`.crew/tasks/t/build-report.md\`
Artifact to write: \`.crew/tasks/t/review.md\`
Command: \`bash roleworks/scripts/check-handoff.sh .crew/tasks/t/review.md\` (exit 0)

## Prompt

Read roleworks/agents/roles/$role.md and review .crew/tasks/t/.
HANDOFF
    if [ "$status" = "cleared" ]; then
      printf 'Cleared: .crew/tasks/t/review.md — exit=0 (check-handoff: PASS)\n' >>"$file"
    fi
  }
  write_e2e_handoff "$d/.crew/tasks/t/handoffs/01-inspector.md" inspector pending

  out="$(cd "$d" && bash scripts/verify.sh 2>&1)"
  rc=$?
  expect_exit "e2e closeout: an unresolved pending handoff leaves verify failing" 1 "$rc" "$out"
  expect_contains "e2e closeout: the failure is the closeout check" 'no Captain closing row' "$out"

  cat >"$d/.crew/tasks/t/review.md" <<'REVIEW'
# Review — t

Verdict: PASS

Session: fresh

## Commands run

- `bash roleworks/scripts/check-handoff.sh .crew/tasks/t/review.md` — exit=0

Not run: nothing

Artifact: `.crew/tasks/t/review.md`
REVIEW
  write_e2e_handoff "$d/.crew/tasks/t/handoffs/01-inspector.md" inspector cleared
  out="$(cd "$d" && bash scripts/verify.sh 2>&1)"
  rc=$?
  expect_exit "e2e closeout: a cleared handoff without a Captain report still fails" 1 "$rc" "$out"

  cat >"$d/.crew/tasks/t/report.md" <<REPORT
# Closeout report — t

Status line: t — ACCEPTED

Outcome: ACCEPTED

Final commit: \`$builder_head\`

Session: same-session

## Delivered

Shipped \`src/app.js\`.

\`\`\`bash
node src/app.js
\`\`\`

## Verified

| Check | Status | Evidence | Coverage boundary |
| --- | --- | --- | --- |
| App loads | Passed | \`node -e 1\` — exit=0 | syntax only |
| Browser interaction | Skipped | Browser absent | rendered behavior unverified |

## Open evidence

Not proven: browser interaction.

## Baseline and scope

- Baseline commit: \`$hired_head\`.
- Original scope command: none — exit=0.
- Allow-list change: none.
- Rerun: none — exit=0 on \`$builder_head\`.

## Contributors

- Captain — scoped, routed and closed the work → \`.crew/tasks/t/report.md\`
- Builder — added src/app.js → \`.crew/tasks/t/build-report.md\`

Pending handoffs: none
REPORT
  printf '| Captain | `.crew/tasks/t/report.md` | `bash roleworks/scripts/check-closeout.sh t` | 0 | ACCEPTED |\n' \
    >>"$d/.crew/tasks/t/assembly.md"
  out="$(cd "$d" && bash roleworks/scripts/export-report.sh t 2>&1)"
  rc=$?
  expect_exit "e2e closeout: export-report copies the closeout report" 0 "$rc" "$out"
  if [ -f "$d/docs/reports/t.md" ]; then
    ok "e2e closeout: the durable export exists"
  else
    no "e2e closeout: the durable export exists"
  fi
  git -C "$d" add -A
  git -C "$d" commit -qm 'docs: export closeout report'
  out="$(cd "$d" && bash scripts/verify.sh 2>&1)"
  rc=$?
  expect_exit "e2e closeout: a valid report, cleared handoff and export pass full verify" 0 "$rc" "$out"
  expect_contains "e2e closeout: verify ran the closeout check" '==> closeout' "$out"
else
  skipped "end-to-end closeout (scripts/hire.sh, check-closeout.sh or CREW.md absent)"
fi

printf '\nselftest: %d passed, %d failed, %d skipped.\n' "$pass" "$fail" "$skip"
[ "$fail" -eq 0 ]
