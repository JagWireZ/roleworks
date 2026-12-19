# Guardrails

The rules that keep agent work reviewable, reversible and honest. Each one names
how it is enforced. This page is the registry: every rule, its level and its
owner.

## Enforcement levels

| Level | Meaning | Breaking it means |
| --- | --- | --- |
| **Enforced** | A command fails, or a human is technically required | `scripts/verify.sh` exits non-zero, or the action was blocked |
| **Documented** | Written here and in `CREW.md`; a human reviews the diff | The Inspector must call it out explicitly |
| **Advisory** | Guidance and taste; not checked | Discussed in review, not a failure |

Never upgrade a rule to "enforced" without a command that proves it, and never
leave a rule labeled "enforced" after its check is removed.

## Registry

### 1. Scope

- **Stay in scope.** Only what the task requires; unrelated cleanup is a separate
  request. — *Documented*
- **No unrequested dependencies, services or infrastructure.** A third-party
  service needs human approval, including cost. — *Documented*
- **Dependency licenses stay inside the allow-list** in
  [`decisions/0003`](./decisions/0003-dependency-and-license-policy.md).
  Anything else needs a recorded exception. — *Enforced over installed
  dependencies by `scripts/check-licenses.sh` (Node native; Go, Python and Rust
  via `go-licenses`, `pip-licenses`, `cargo-deny`). A missing checker reports
  `skipped`, never `pass`. Expressions are read as SPDX (`WITH` > `AND` > `OR`,
  parentheses honoured), and an expression that does not parse fails closed. The
  approval itself stays a human gate.*
- **Changes stay inside the task's declared paths.** The agent proposes the path
  set and the human approves it. — *Opt-in enforced:
  `SCOPE_PATHS="src/ tests/" ./scripts/verify.sh` fails and names every changed
  file outside the list. Crew infrastructure is excluded: `.crew/`, the pinned
  crew folder and the overlay folder are read from `check-crew.sh --print` (same
  set as `check-task.sh`) and printed under `ignored:` when present; product
  paths stay strict. Not labeled Enforced, because unset disables the check.*

### 2. Blast radius

- **Repository-confined.** No reads or writes outside the repository unless the
  human gives an exact path. — *Documented*
- **No history surgery.** No force-push, commit rewriting or deleting others'
  work without explicit instruction. — *Documented*
- **Irreversible external effects need a human gate.** All five stay with the
  human owner; no agent holds approval:
  1. deploy or publish outside the repository,
  2. push to a shared branch,
  3. package, library or crew release,
  4. any spend,
  5. any migration against real data.
  — *Documented. The human is the only gate until a required CI check exists
  ([`ci-contract.md`](./ci-contract.md)); two hosts mean two policies
  ([`decisions/0004`](./decisions/0004-hosting-and-default-branch.md)).*
- **Destructive commands are never run to "clean up"** (`rm -rf`, `DROP`,
  `git reset --hard`). — *Documented*

### 3. Secrets and data

- **No secrets in the repo.** `.env` is git-ignored; required keys are documented
  by name in `.env.example`. — *Enforced by `.gitignore` for env files, and by
  the scanner for everything else*
- **No real user data in fixtures, tests or logs.** — *Documented*
- **Secret scanning.** gitleaks, installed by the host with
  `scripts/install-scanners.sh` at a pinned version and checksum; preinstalled
  only at build time (`hire.sh` never installs it); `skipped (tool missing)` when
  absent, never `pass` ([`decisions/0002`](./decisions/0002-secret-scanning.md),
  [`decisions/0017`](./decisions/0017-scanner-strictness-transition.md)). —
  *Enforced when gitleaks is installed and in CI, where the committed adapters
  run `REQUIRE_SCANNERS=1`: `verify.sh` scans the working tree (`secrets`) and
  git history (`secrets-history`) and fails on a finding. In this warning
  release a missing scanner warns (`SCANNER WARNING`) without failing; from the
  next minor release it fails by default unless `ALLOW_SKIPPED_SCANNERS=1` is
  set. Running outside CI without the scanner installed is a known bypass.*
- **History secret scan schedule.** `secrets-history` runs with full verify on
  every pull request through the CI adapters; a large repository may run it
  nightly instead with `./scripts/verify.sh --only secrets-history`. — *Enforced
  as a scanner check when gitleaks is installed (same skip/warning rules as
  `secrets`); the schedule itself is Documented.*

### 4. Truthfulness

- **Never claim a check you did not run.** Report skipped, failed and unrun
  checks explicitly. — *Documented*
- **No false "done".** The definition of done in `CREW.md` is the only bar. —
  *Documented*
- **No weakening of checks to make them pass** (skipped tests, relaxed
  assertions, swallowed errors, suppressions). If the requested behavior needs
  it, say so and verify that behavior directly. — *Documented*
- **Unverified is stated as unverified.** A UI change not looked at is reported
  as not viewed. — *Documented*
- **Review findings are evidenced and nits capped at five.** When a report has a `## Findings` section, each finding names `file:line` and at most five nits are allowed. — *Enforced by `scripts/check-handoff.sh`.*
- **Reports state what a check establishes.** Every report carries an evidence
  table: `Check (what it establishes) | Status | Evidence | Coverage boundary`.
  Statuses are exactly `Passed`, `Failed` or `Skipped`; `Skipped` requires a
  reason and is never treated as passed. Keep the coverage limit beside the
  verdict: HTTP asset serving is not rendered/flipped interaction, and a
  missing-module failure is not evidence that assertions catch bad data. —
  *Enforced for the evidence-table status vocabulary where a table with a
  `Coverage boundary` header is present by `scripts/check-handoff.sh` and
  `scripts/check-closeout.sh`; the honesty of prose stays Documented.*
- **No aggregate omission.** If a command failed at any point — including the
  first scope run — the report lists it with its exit, then the rerun with its
  exit, the baseline checkout and any owner-approved allow-list change, and the
  final commit. Never say "all commands passed" when one returned non-zero
  earlier. — *Documented; the baseline/scope block is part of `build-report.md`
  and `report.md`.*
- **Inspector claim check.** `review.md` maps each claimed check in the
  Builder/Gauntlet reports to evidence and supported/unsupported; a claim like
  "interaction verified by preview smoke" when only HTTP asset serving ran is a
  blocking finding. Session mode (`fresh | same-session | sub-agent | forwarded`
  plus handoff path if forwarded) is recorded as a declaration, not proof of
  execution. — *Documented.*

### 5. Verification

- **One entry point.** `./scripts/verify.sh` must pass before "done". Exit codes stay `0` pass (skips under `NOT PROVEN`), `1` fail, `2` usage; `scripts/stop-hook.sh` is the opt-in wrapper turning a failure into exit `2` feedback. — *Enforced*
- **Any pipeline runs the same command:** checkout, then
  `bash ./scripts/verify.sh` at the host root, exit status is the gate. No
  discovery logic in YAML, no provider file in the crew. — *Documented*
- **A required gate blocks merges.** Provider-specific: required status check or
  branch policy. — *Documented, not enforced here*
- **The project layout is the host's to define.** Paths named in `AGENTS.md` must
  exist. With `layout=` set in `roster.conf`, every listed path must exist and
  every top-level folder must be listed; unset, an unlisted folder is a notice. —
  *Enforced for the crew by `scripts/check-docs.sh`; opt-in for a host. A config
  may tighten this check, never weaken it.*
- **A green run names what it did not prove.** Every skipped check is printed
  under `NOT PROVEN:` before the summary. Each scanner reports `passed`,
  `failed` or `skipped (tool missing)` and a `scanners:` line counts them.
  `REQUIRE_SCANNERS=1` turns a skipped `secrets`, `secrets-history` or `licenses`
  scan into a failure; this warning release also prints `SCANNER WARNING` for a
  skipped scanner, and the next minor makes that a failure by default unless
  `ALLOW_SKIPPED_SCANNERS=1` is set. — *Enforced by `scripts/verify.sh`; the
  strict-by-default step is announced in the plan and changelog.*
- **Work in your own files, not in the crew folder.** The pinned folder is vendor
  content: an edit to a tracked file is replaced on the next pin move, while
  `crew-local/` survives it. — *Advisory: nothing checks it*
- **A `Size: small` brief stays within `small_diff_limit=` changed lines (default 200).** — *Enforced in host mode by `scripts/check-size.sh` (`size`); no scratch skips as `NOT PROVEN:`.*
- **Pre-commit hook running `verify.sh`.** — *Enforced once installed (opt-in):*
  `./scripts/install-hooks.sh`. Bypassable with `git commit --no-verify`.

### 6. Knowledge

- **Decisions are recorded** in `docs/decisions/` when reversal is expensive. —
  *Documented*
- **Docs change with the code** they describe. — *Documented*
- **Handoffs carry artifacts**, never verbal summaries. — *Documented*
- **Task artifacts have one home:**
  `.crew/tasks/<task-id>/` at the host root holds `brief.md`, `build-report.md`,
  `test-report.md`, `review.md`, `acceptance-report.md`, `sentinel-report.md`,
  the Captain's `report.md`, pending/cleared `handoffs/<NN>-<role>.md`, and the
  `assembly.md` log. The templates in `agents/prompts/` are read-only input: copy
  them, never edit them in place. The optional durable export of `report.md` is
  `docs/reports/<task>.md`, host-owned and outside `.crew/`, written by
  `scripts/export-report.sh <task>`. —
  *Documented. `.crew/` is scratch: it survives context loss on one machine, not
  a clone, and `git clean -xdf` deletes it. Durable decisions go to
  `docs/decisions/`.*
- **The Captain writes the closeout report.** A task is not complete until
  `.crew/tasks/<task>/report.md` exists and the closing row in `assembly.md`
  records the outcome, written in the same step. The report is the task's entry
  point: Outcome, Final commit, Delivered, Verified table, Open evidence, Baseline
  and scope, Contributors (one line per role that acted, links to detailed
  artifacts, explicit shared-file ownership such as Scribe's docs), and
  `Pending handoffs: none` only after all are cleared. — *Enforced locally when
  task scratch exists by `scripts/check-closeout.sh`, wired into `verify.sh` in
  host mode as the `closeout` check: it fails an open task with activity beyond
  the brief, a missing/incomplete report, a mismatched outcome/review, invalid
  Verified rows, a pending handoff, or a missing/mismatched export when
  `docs/reports/` exists. Not provable from a clone because `.crew/` is
  git-ignored: with no task scratch the check exits `3` (skipped), named under
  `NOT PROVEN:`.*
- **Mid-task verification.** Full `./scripts/verify.sh` is the completion gate.
  While a task is open beyond the brief its `closeout` check fails by design;
  mid-task roles run targeted checks (`./scripts/verify.sh --only <check>`) and
  reserve full verify for closeout. — *Documented; by design of the `closeout`
  check.*
- **The handoff banner names the actor:** one line per handoff,
  `[crew] <role> — <what it does> → <artifact>`, with the same rows in
  `.crew/tasks/<task>/assembly.md`. An exit status in either is copied from a
  command that ran in that session, and neither replaces the report's `exit=`
  line. — *Documented. `scripts/check-handoff.sh` reads the report's four slots;
  it does not read the banner or the log, so this is not Enforced.*
- **Handoff slots are fixed:** `Verdict:` (PASS, FAIL or BLOCKED), a command
  status (`exit=<n>`, `exit <n>` or `Exit status: <n>`), a `Not run:` or
  `Not checked:` line, and an artifact path (`.crew/tasks/<task>/<file>`). — *Enforced
  for the report shape by `scripts/check-handoff.sh <report>`, which names every
  missing slot. Whether a report was written at all stays Documented.*
- **A blocked agent stops and reports.** One message naming the blocker, two
  options and a recommendation, then it waits. No fourth run at a failing
  approach, and no widening scope to get unblocked.

### 7. Team

- **Every prompt is a task.** A question, a review, a one-line fix or a docs tweak
  enters through the Captain like a feature; size is not an exemption. A session
  that edits tracked files with no open brief has skipped the team. — *Enforced
  for a changed working tree in a host by `scripts/check-task.sh`, run as the
  `task` check: tracked product files that differ from HEAD need an open
  `.crew/tasks/*/brief.md`. A prompt that changes nothing, and whether a session
  actually routed it, are not observable; that part stays Documented.*
- **Committed product changes carry their brief.** Commits in `BASE..HEAD`
  touching product paths carry `Crew-Task: <task-id>`; paths come from
  `product_paths=` or `SCOPE_PATHS` (unset skips as `NOT PROVEN:`), and
  `require_task_trailer=warn|on|off` starts at `warn`. Docs-only and bot commits
  are allow-listed; `PR_TITLE`/`PR_BODY_FILE` cover squash merges. — *Enforced in
  host mode by `scripts/check-history.sh` (`history`); the opt-in
  `commit-msg` hook adds the trailer only from the single open brief.*
- **Protected paths need a listed owner when CODEOWNERS exists.** Coverage of acceptance tests, `scripts/`, CI config, `roster.conf` and `AGENTS.md`. — *Opt-in enforced by `scripts/check-ownership.sh` (`ownership`) when a host commits CODEOWNERS; hosts without it are not failed by default.*
- **Inspector is not the author.** — *Documented. No command proves who wrote a
  change; the human gate is the enforcement.*
- **Sentinel and Scout get fresh sessions.** Sentinel may never approve a change
  it authored (dependency/secret/config review stays independent); Scout's
  contract is a first-time user in a clean environment, not the author's session.
  Inspector, Sentinel and Scout require a fresh session; Captain/Builder/Gauntlet
  may continue in one session; Scribe may share with Builder with explicit file
  ownership; Dispatcher is fresh enough for the release check and keeps the human
  gate. — *Documented. Freshness is a protocol requirement no command can prove;
  reports record a `Session:` declaration, not proof of execution.*
- **Handoff fallback when sub-agents are unavailable.** If the harness cannot
  start a fresh session for Inspector, Sentinel or Scout, the current session
  writes one pending handoff per role at
  `.crew/tasks/<task>/handoffs/<NN>-<role>.md` from
  `agents/prompts/session-handoff.md`, updates the report/assembly first, stops
  that branch, and prints `[crew] INCOMPLETE — N handoff(s) pending. Forward
  <path> to a fresh session; task is not complete until handoffs are cleared and
  Captain closeout is recorded.` The cleared file records `Status: cleared`, the
  artifact path, `exit=<n>` and the checker result; clearing records the
  hand-off, not the identity of the executing session. — *Enforced for pending
  handoffs by `scripts/check-closeout.sh` (any `Status: pending` fails); whether
  the user actually forwarded it and a fresh session ran stays Documented.*
- **The Captain assigns the roles.** A request enters through the Captain, and
  the human does not name the role; an agent does not self-promote. One session may
  act as Captain and then Builder for the same request. It may not act as Inspector
  for a change it wrote. — *Documented*
- **The Captain opens and closes the review.** After the build the Captain hands
  the brief and the reports to Inspector; after the review the report comes back to
  the Captain, who writes `report.md` and records `ACCEPTED`, `CHANGES REQUESTED`
  or `BLOCKED` as the closing row of `assembly.md` in the same step. A task with
  no `review.md`, or with changes requested and no next pass, is open. —
  *Enforced locally when scratch exists by `scripts/check-closeout.sh` (closing
  row + report + review agreement); not provable from a clone.*
- **Skills are named** in the final report when used. — *Advisory*
- **Roles come from the config.** `roles=` names the staffed team; `skills.conf`
  toggles skills by `owner:` header. Brief tables list only assigned roles; Scout
  defaults for user-facing/UI/workflow/setup changes, Sentinel for dependency/
  secret/config/permission/trust-boundary changes. — *Documented. `scripts/check-crew.sh` checks
  skill files/headers; whether the Captain assigns only matching skills is unobservable.*
- **Delegation is opt-in and off by default.** Only builder, scout, gauntlet,
  inspector and sentinel may delegate, capped at `max_workers` (3), with disjoint
  writer scopes and worker evidence; Captain/Dispatcher may not. — *Enforced by `scripts/check-delegation.sh`; worker identity/freshness stay Documented.*
- **The role floor holds:** an Inspector whenever a Builder is enabled. —
  *Enforced by `scripts/check-crew.sh`: `builder` with no `inspector` fails the
  `crew` check.*

### 8. Tool use and cost

What an agent may run unsupervised:

- **Free:** reads, searches, `git status`/`diff`/`log`, linters, type checks,
  tests, `./scripts/verify.sh`, dependency installs into a project-local
  directory or virtual environment, and `git commit` of its own work.
- **Ask first:** network calls beyond package installation, `git push`, any
  deploy or publish, `rm -rf` and other destructive commands, `git reset --hard`,
  database migrations, and anything that spends money.

Limits, sized to stop a runaway agent rather than a legitimate one:

- **3 attempts** per failing check, then stop and escalate.
- **40 agent turns** per task, then stop and report what remains.
- **A daily spend cap**, set by the human before the run and recorded in the task
  report.

The **model** a role runs on is the harness's setting. A host may record a label
in `roster.conf` (`model.all`, `model.<role>`); the Captain copies it into the
brief, and the `crew` check validates the key's shape only. — *Documented: no
command can read the model a harness ran.*

*The attempt and turn caps are enforced by the harness, not by `scripts/verify.sh`,
which cannot police its own budget, so they stay Documented.*

### Limits the config may tighten

`roster.conf` may set the two caps **below** these defaults, never above
(schema: [`crew-config.md`](./crew-config.md)).

| Key | Default and ceiling | Configurable |
| --- | --- | --- |
| `max_attempts` | 3 | Down only; a value above 3 fails the `crew` check |
| `max_turns` | 40 | Down only; a value above 40 fails the `crew` check |

The five human gates in §2 are not keys at all: no config value adds, removes or
weakens one, and the ceilings (3 and 40) are fixed. A lower limit needs no
approval; moving a ceiling needs the human and a change to this registry.

## Gaps

A green gate is not a proven one. A fresh crew checkout reports `secrets`,
`secrets-history`, `licenses` and `crew` as `skipped`; a fresh host skips more.
`verify.sh` prints those names under `NOT PROVEN:` and a `SCANNER WARNING` in
this warning release, and `REQUIRE_SCANNERS=1` turns them into failures where the
pipeline needs proof. Run `scripts/install-scanners.sh` (host-run, never from
`hire.sh`) to install the pinned scanner. The following minor uses strict
scanner mode by default; `ALLOW_SKIPPED_SCANNERS=1` is the documented opt-out
and prints the same `NOT PROVEN:` banner.

Accepted gaps, each naming who closes it:

- No pipeline runs `verify.sh` automatically: "enforced" means "enforced when
  run", or when the opt-in pre-commit hook is installed. Adapters belong to the
  host ([`ci-contract.md`](./ci-contract.md)).
- License checking covers Node out of the box; Go, Python and Rust need their
  checker installed or report `skipped`. A polyglot project needs every checker.
- Cost and rate limits (§8) are harness settings, not repository checks.
- Diff scope uses `SCOPE_PATHS` or `product_paths=`; with neither set host mode
  prints a `SCOPE WARNING` and checks no paths. The base defaults to the merge
  base with `origin/master`; a clean tree at the base fails loudly. Crew
  infrastructure is excluded and printed under `ignored:`.
- The task gate sees the working tree, not history or chat: a committed change
  with no brief passes in `check-task.sh` (the separate `history` check covers
  committed product changes once `product_paths=` is set), a clean CI checkout
  has nothing to attribute, and a brief written after the edit still counts.
- The history trailer check starts in warning mode (`require_task_trailer=warn`);
  squash/rebase merges can drop trailers and rely on the PR title/body fallback or
  on `product_paths=`/`SCOPE_PATHS` being set (unset skips as `NOT PROVEN:`).
- Closeout is enforced locally when task scratch exists: `.crew/` is git-ignored,
  so a clone or CI checkout with no `.crew/tasks` reports `closeout` as skipped
  (exit `3`), never passed. Session freshness (Inspector, Sentinel, Scout) and
  who actually executed a forwarded handoff are protocol requirements no command
  can prove; the `Session:` line is a declaration.

## Changing a guardrail

1. Propose the change and state which rule it affects.
2. If weakening, explain why and what replaces the protection.
3. Update this registry in the same commit; leave no stale levels.
4. The human approves any change to an *Enforced* rule.
