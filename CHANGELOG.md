# Changelog

Written for hosts: each entry says what a host must do when it moves the pin,
not what changed here. Versions follow SemVer, and the tag is the only place a
version is recorded: the crew carries no version file, and `roster.conf` declares
no version.

Entries up to `0.3.0` describe the copy era and are kept as history. Read "a copy
of the template" in them as "a pinned crew folder"; the hire story is
[`docs/hiring.md`](./docs/hiring.md).

## [Unreleased]

A task is now complete only when the Captain writes a closeout `report.md` and
records the closing row in `assembly.md` in the same step; a clean committed
worktree without them fails the new `closeout` check in host mode. Reports carry
an evidence table (Check | Status | Evidence | Coverage boundary) with statuses
exactly `Passed`, `Failed` or `Skipped`, baseline/scope rerun disclosure, and
Inspector's claims-checked table. Inspector, Sentinel and Scout run in fresh
sessions; when a harness cannot start one, the session writes a forwardable
pending handoff under `.crew/tasks/<task>/handoffs/` and marks the task
incomplete. `check-scope.sh` excludes crew infrastructure and prints it under
`ignored:`.

**Breaking.** The new closeout, session and handoff wording lives in the
host-owned `AGENTS.md`, which the installer never overwrites. An existing host
keeps the old wording until it edits the file by hand; see **Upgrade notes**.

**Upcoming (next minor) — scanner strict default.** This release is the scanner
warning release: a skipped `secrets`, `secrets-history` or `licenses` check still
exits `0` and prints `SCANNER WARNING`. The next minor release makes skipped
scanner checks fail by default; set `ALLOW_SKIPPED_SCANNERS=1` to opt out then,
or set `REQUIRE_SCANNERS=1` (as the CI adapters do) to opt in now, and run
`bash roleworks/scripts/install-scanners.sh` to install the pinned scanner.

The skill library grew from 10 to 76 skills and host skill management moved to
its own toggle file. Hosts now enable or disable any available skill with one
`<name>=on|off` line in `skills.conf`; `roster.conf` keeps roles, stack notes,
layout, limits and model labels.

**Breaking.** `roster.conf` no longer accepts `skills.all` or `skills.<role>`;
the `crew` check fails on them and points at `skills.conf`. Existing hosts must
create `skills.conf` from `agents/templates/skills.host.conf` (or run the
installer, which writes it when absent) and move their enabled skills there.

### Added

- Delegation option (off by default): `delegate.builder|scout|gauntlet|inspector|sentinel=on|off`
  and `max_workers` (default and ceiling 3) in `roster.conf`; `docs/delegation.md`
  with the shared rules and per-role table; `Workers:` tables in role report
  templates; `scripts/check-delegation.sh` run as the host `delegation` check
  for caps, overlapping Builder scopes, missing evidence and role eligibility;
  Captain and Dispatcher may not delegate. Workers are not roles and never count
  toward the Inspector floor; worker identity and session freshness stay
  Documented. With delegation off, tasks behave as before.
- Workstream 8 hardening: `agents/templates/CODEOWNERS.host` and opt-in
  `scripts/check-ownership.sh` (`ownership` only when a host commits CODEOWNERS);
  `agents/templates/REVIEW.host.md` and `review_by_risk=off|on` /
  `high_risk_paths=` config keys; `scripts/check-handoff.sh` validates `## Findings`
  `file:line` evidence and the five-nit cap; `scripts/stop-hook.sh` turns a
  failing `verify.sh` into exit `2` feedback with the three-attempt cap while
  leaving `verify.sh` exit codes unchanged. Harness recipes (deny rules,
  sandbox/cloud, acceptance-test protection, stop hook) are documented in
  `docs/harness-interop.md`.
- `scripts/gen-guardrail-summary.sh` and a generated `## What is enforced`
  table in `README.md`, derived from `docs/guardrails.md`; `check-docs.sh` (and
  therefore `verify.sh` and the CI adapters) fails when the table is stale.
- Diff scope now falls back to `product_paths=` in `roster.conf` when
  `SCOPE_PATHS` is unset, and host mode prints a loud `SCOPE WARNING` when
  neither is set rather than guessing a default. `hire.sh --product-paths`
  writes the value into a new `roster.conf`.
- Supply-chain and platform notes: tag archive checksums and signature
  verification in `docs/releasing.md`; Windows matrix/scanner limits and the
  pending Python example stack recorded in `docs/compatibility.md`.
- Release and stability docs: `README.md` and `docs/hiring.md` use the real
  repository URL with no `<repo-url>` placeholder; `docs/releasing.md` now has
  the GitHub Release step, signed-tag guidance and the release checklist;
  `docs/compatibility.md` lists the 1.0 exit criteria.
- Minimal crew path: `scripts/hire.sh --crew minimal` writes
  `roles=captain builder inspector` (never the default), keeping the Inspector
  floor and the five human gates; `agents/prompts/handoff.md` is the compact
  Builder report, and `docs/minimum-crew.md` states the reduced assurance.
- `small_diff_limit=` in `roster.conf` (default 200) and `Size: small|standard`
  in `task-brief.md`; `scripts/check-size.sh` runs as the host `size` check and
  fails a small task over the limit.
- `scripts/check-history.sh` and the `history` check (host mode): commits in
  `BASE..HEAD` touching product paths need a `Crew-Task: <task-id>` trailer,
  with docs-only and dependency-bot commits allow-listed and a
  `PR_TITLE`/`PR_BODY_FILE` squash-merge fallback. `product_paths=` and
  `require_task_trailer=warn|on|off` were added to `roster.conf` (warn is the
  default for this release; `SCOPE_PATHS` overrides `product_paths=` per run,
  and unset skips with `NOT PROVEN:`). The CI adapters pass the PR title/body.
- `scripts/install-hooks.sh --commit-msg`: opt-in hook that adds
  `Crew-Task: <task-id>` only from the single open brief; it never invents an
  id or commits.
- `scripts/install-scanners.sh`: host-run installer for the supported scanners at
  pinned versions (gitleaks 8.30.1, checksum verified from the release checksum
  file, Linux/macOS x64/arm64). Supports `--dir` and `--dry-run`; never run by
  `hire.sh`, which still installs no tools.
- `scripts/check-secrets-history.sh`: separate history secret scan
  (`secrets-history`) over git history, with optional `HISTORY_BASE=<rev>`; runs
  on every pull request through the CI adapters or nightly on large repositories
  with `./scripts/verify.sh --only secrets-history`. Skips (exit `3`) when
  gitleaks is absent or the root is not a git worktree.
- Scanner state reporting in `scripts/verify.sh`: each scanner prints `passed`,
  `failed` or `skipped (tool missing)`, and a final `scanners:` line counts them.
  This warning release prints a `SCANNER WARNING` for skipped scanners while
  still exiting `0`; `REQUIRE_SCANNERS=1` fails immediately and now also covers
  `secrets-history`.
- `docs/decisions/0017-scanner-strictness-transition.md`: the two-release
  scanner strictness transition.
- `agents/templates/ci/`: host-owned CI adapter templates — `verify.github.yml`,
  `verify.gitlab-ci.yml` and `verify.generic.sh` — that check out submodules and
  full history, call `scripts/install-scanners.sh` and run `verify.sh` with
  `REQUIRE_TOOLING=1` and `REQUIRE_SCANNERS=1`. They are never run from the crew
  folder; this repository still ships no `.github/` or `.gitlab-ci.yml`. Copy
  one by hand, or run `bash roleworks/scripts/hire.sh --with-ci github|gitlab`.
- `scripts/hire.sh --with-ci github|gitlab`: opt-in flag that writes one CI
  adapter file (`.github/workflows/verify.yml` or `.gitlab-ci.yml`), lists the
  exact path under `--dry-run`, keeps an identical existing file with exit `0`
  and refuses a different existing file before writing anything. Without the
  flag it writes nothing CI-related and prints the manual copy step.
- `docs/branch-protection.md`: checklist for requiring the `verify` check,
  requiring up-to-date branches, blocking force pushes and including
  administrators on GitHub, GitLab and other providers; linked from
  `docs/ci-contract.md`, `docs/hiring.md` and the README.
- `docs/decisions/0016-host-owned-ci-adapters.md`: CI templates are host-owned
  adapters, never run from the crew folder.
- `agents/prompts/captain-report.md`: the closeout `report.md` template — the
task's short entry point with `Outcome:`, `Final commit:`, `Delivered:`, a
`Verified:` table, `Open evidence:` / `Not proven:`, `Baseline and scope:`,
`Contributors:` and `Pending handoffs:`.
- `agents/prompts/sentinel-report.md`: Sentinel's report file with the four
`check-handoff.sh` slots, risk table and evidence rows for dependency licenses,
secret scan and exposure review.
- `agents/prompts/session-handoff.md`: the forwardable pending-handoff template at
`.crew/tasks/<task>/handoffs/<NN>-<role>.md`.
- `scripts/check-closeout.sh`: closeout validator, wired into `verify.sh` in host
mode as the `closeout` check (exit `3` skipped when no `.crew/tasks` scratch
exists). Enforces the closing row + `report.md`, outcome/review agreement,
Verified status vocabulary and evidence, cleared handoffs, and export parity.
- `scripts/export-report.sh <task>`: copies the closeout report to the optional
host-owned durable path `docs/reports/<task>.md`.
- `docs/decisions/0014-required-closeout-report.md` and
`docs/decisions/0015-role-sessions-and-handoff-fallback.md`.
- 66 new skills under `agents/skills/core/`, `roles/` and `domains/`, covering
the Captain, Builder, Gauntlet, Inspector, Sentinel, Scribe, Scout and
Dispatcher roles plus compliance/security domains (`hipaa`, `fedramp`, `soc2`,
`pci-dss`, `gdpr`, `iso-27001`, `cis-controls`). All are `Draft` until a
project runs them; catalog and defaults in `agents/skills/README.md`.
- `skills.conf`: one line per available skill (`<name>=on|off`, missing is off),
validated by `scripts/check-crew.sh`; `--print skills` returns the enabled
list.
- `agents/templates/skills.host.conf`: the default toggles `scripts/hire.sh`
writes once and never overwrites. All core, role-craft and generic domain
skills are on by default; the seven compliance regimes are off.
- `docs/decisions/0013-skill-enable-toggles.md`.

### Changed

- `agents/templates/ci/` call `scripts/install-scanners.sh` instead of carrying
  their own scanner download step; the pinned scanner version now lives in one
  place.
- `docs/guardrails.md`, `docs/ci-contract.md`, `docs/compatibility.md`,
  `docs/branch-protection.md`, `docs/hiring.md`, `CREW.md` and the host contract
  scaffold describe the scanner states, warning mode and history scan.
- `scripts/check-scope.sh` resolves `crew_dir` and `overlay_dir` through
  `check-crew.sh --print` and excludes `.crew/`, the crew folder and the overlay
  from changed-path collection, matching `check-task.sh`; excluded paths are
  printed under `ignored:` when present. Product paths stay strict.
- `scripts/check-handoff.sh` validates evidence-table statuses (`Passed`,
  `Failed`, `Skipped`) and requires a reason on `Skipped` rows where a table with
  a `Coverage boundary` header is present.
- `scripts/verify.sh` (host mode) runs `closeout`; `scripts/check-docs.sh` also
  checks the prompts catalog; `docs/context-budget.md` line counts and ceilings
  were updated for the grown always-loaded set.
- `agents/prompts/build-report.md`, `test-report.md`, `review.md` and
  `acceptance-report.md`: evidence table with coverage boundary, `Session:`
  declaration, baseline/scope disclosure, Scribe ownership marking, and
  Inspector's claims-checked table.
- `agents/roles/` and `agents/roles/README.md`: session requirements for every
  role (Inspector/Sentinel/Scout fresh), Captain closeout report procedure,
  Sentinel report file, staffing/Skills rules for assigned roles only, Scout
  default for user-facing changes, and mid-task targeted-check workflow.
- `agents/prompts/task-brief.md`, `agents/roles/captain.md`: Assigned roles and
  slices mapping; Skills lists only assigned roles; Scout default with named
  journey; unstaffed enabled roles are not listed.
- `agents/prompts/assembly-log.md`, `agents/skills/core/handoff.md`: closing row
  points at `report.md` and records the closeout command/exit; handoff fallback
  and cleared handoff fields documented.
- `scripts/check-crew.sh` validates `roster.conf` and `skills.conf`, rejects
  legacy `skills.*` keys with a pointer to `skills.conf`, and names the file and
  line in every failure.
- `scripts/hire.sh` writes five host-owned files: adds `skills.conf` and updates
the roster, appended contract block and next-step output.
- `agents/roles/captain.md`, `agents/prompts/task-brief.md`,
`agents/templates/AGENTS.host.md` and the host-facing docs resolve skills from
`skills.conf` toggles and the skill's `owner:` header.
- `scripts/check-task.sh` excludes `skills.conf` from the task attribution gate,
like the other installer-owned files.
- `docs/context-budget.md` includes `skills.conf` in the Captain's set.
- `tests` in `scripts/selftest.sh` cover the new toggles, missing/invalid/legacy
config, and the installer's `skills.conf` output.

The review loop now closes through the Captain. Builder and Gauntlet leave report
files a fresh session can read, the Captain hands the change to Inspector after
the build, and the Captain records the outcome — so a task can no longer end at
"start an Inspector session" with no review.

A prompt can no longer be answered around the team either. Every prompt is a
task, a question and a one-line fix included, and a host whose tracked files
differ from `HEAD` with no open brief now fails the new `task` check instead of
passing quietly.

**Breaking.** The new step lives in the host-owned `AGENTS.md`, which the
installer never overwrites. An existing host keeps the old wording until it edits
the file by hand; the paragraphs are quoted under **Upgrade notes**.

### Added

- `agents/prompts/build-report.md`: Builder's handoff artifact at
  `.crew/tasks/<task>/build-report.md`, with the four slots `check-handoff.sh`
  reads.
- `docs/decisions/0011-the-review-loop.md`.
- `scripts/check-task.sh`, run as the `task` check in host mode: fails when
  tracked product files differ from `HEAD` and no open `.crew/tasks/*/brief.md`
  exists. The crew folder, the overlay, `.crew/` and the installer-owned files
  are outside the gate.
- `docs/decisions/0012-every-prompt-is-a-task.md`.

### Changed

- `agents/roles/builder.md` and `agents/roles/gauntlet.md`: the handoff is a
  checked report file, not a closing message.
- `agents/roles/captain.md`: hands the brief and reports to Inspector after the
  build, and records `ACCEPTED`, `CHANGES REQUESTED` or `BLOCKED` as the closing
  row of `assembly.md`.
- `agents/roles/inspector.md`: `review.md` goes back to the Captain.
- `agents/templates/AGENTS.host.md`: a **routing gate** section (no size
  exemption, brief before the first tracked edit, checked report, independent
  review, closing row), and item 7 in **Definition of done**.
- `agents/roles/captain.md` and `agents/roles/README.md`: every prompt is a task;
  a session that finds edits with no brief stops and reports the work as started
  out of process.
- `agents/templates/AGENTS.host.md`, `CREW.md`, `docs/guardrails.md` §6–7,
  `agents/roles/README.md`, `agents/prompts/assembly-log.md`,
  `agents/prompts/task-brief.md`, `agents/skills/handoff.md` and
  `docs/meet-the-team.md` state the return path.
- `scripts/selftest.sh` asserts the build report template ships and the hired
  contract keeps the closing step.
- `docs/context-budget.md` updates the measured counts.

### Upgrade notes

- Edit your `AGENTS.md` by hand; the installer does not rewrite it. Below, keep
  your own crew folder name if it is not `roleworks/`.
- The routing gate now needs the closeout step and report. Replace items 4–5
  and the paragraph after the gate with:

  > 4. `.crew/tasks/<task>/report.md` exists and `.crew/tasks/<task>/assembly.md`
  >    carries the Captain's closing row, written in the same step;
  >    `bash roleworks/scripts/check-closeout.sh <task>` exits 0 and every handoff
  >    is cleared (`Pending handoffs: none`).
  > 5. `./scripts/verify.sh` exits 0 at closeout, or the failure is reported. In a
  >    host it runs the `task` check and the `closeout` check.
  >
  > Full `./scripts/verify.sh` is the completion gate: while a task is open beyond
  > the brief its `closeout` check fails by design; mid-task roles run targeted
  > `./scripts/verify.sh --only <check>` checks and reserve full verify for
  > closeout. Inspector, Sentinel and Scout need fresh sessions; if your harness
  > cannot start one, write `.crew/tasks/<task>/handoffs/<NN>-<role>.md` from
  > `roleworks/agents/prompts/session-handoff.md`, print
  > `[crew] INCOMPLETE — N handoff(s) pending...`, and do not claim the task is
  > done until handoffs are cleared and Captain closeout is recorded.

- In **Working as a team**, make Skills list assigned roles only (roles with no
  slice have no row), assign Scout by default for user-facing/UI/workflow/setup
  changes, and state that Sentinel is assigned for dependency, secret, config,
  permission or trust-boundary changes.

- In **Definition of done**, replace item 7 with:

  > 7. The task is recorded under `.crew/tasks/<task>/`: `brief.md`,
  >    `build-report.md` (`test-report.md` when Gauntlet ran, `sentinel-report.md`
  >    / `acceptance-report.md` when staffed), `review.md` by an author other than
  >    the Builder, `report.md`, and a closing row in `assembly.md` written in the
  >    same step. Every handoff is cleared and `scripts/check-closeout.sh` exits 0.
  >    A change with no review or no closeout report is open, not done: report it
  >    as open rather than claiming completion.

- Add the routing gate before `## First change`:

  > ## The routing gate
  >
  > Every prompt is a task, and every task goes through the Captain before
  > anything else happens. There is no size exemption, no "quick fix" path, and
  > no prompt exempt because the answer seems obvious.
  >
  > The gate is mechanical, in this order:
  >
  > 1. `.crew/tasks/<task>/brief.md` exists before the first edit to a tracked
  >    file.
  > 2. For a change: `.crew/tasks/<task>/build-report.md` exists and
  >    `bash roleworks/scripts/check-handoff.sh` exits 0 before the turn ends.
  > 3. A change to tracked files has `review.md` from a session that did not
  >    write it before the task is called done.
  > 4. `.crew/tasks/<task>/assembly.md` carries the Captain's closing row.
  > 5. `./scripts/verify.sh` exits 0, or the failure is reported. In a host it
  >    runs the `task` check, which fails while tracked files differ and no open
  >    brief exists.
  >
  > If you have already edited tracked files and no brief exists, stop. Write the
  > brief, say in the final message that the work started out of process, and do
  > not present it as complete.

- In **Definition of done**, add:

  > 7. The task is recorded under `.crew/tasks/<task>/`: `brief.md`,
  >    `build-report.md` (`test-report.md` when Gauntlet ran), `review.md` by an
  >    author other than the Builder, and a closing row in `assembly.md`. A
  >    change with no review is open, not done: report it as open rather than
  >    claiming completion.

- In the paragraph that begins "**Route the work, then carry it on.**", replace
  the sentence "If you cannot start the next role in this session..." with:

  > After the Builder's report (and Gauntlet's test report, when it is staffed), a
  > session that did not write the change opens as Captain and hands the brief and
  > the reports to Inspector. If your harness cannot start that session, write the
  > artifacts, name the next role, its input paths and the acceptance command, and
  > stop: the human starts the session but does not choose the role.

- After the paragraph that begins "Each handoff carries an artifact", add:

  > The Inspector's `review.md` comes back to the Captain, who records the outcome
  > as the closing row of the assembly log: `ACCEPTED`, `CHANGES REQUESTED` (the
  > findings go back to Builder) or `BLOCKED` (the decision the human owes). A task
  > with no review, or with changes requested and no next pass, is not done.

- Nothing else changes: `roster.conf` keys, roles, skills, commands and the check
  interfaces are the ones `0.11.0` shipped. There is no version file — the tag is
  the version.

## [0.11.0] — 2026-12-14

A plain prompt now starts the crew. The host contract says a request enters as
Captain and that one session may carry it to Builder, so a first task takes one
prompt instead of four. Each handoff says who acted, and the run leaves an
assembly log beside the brief.

**Breaking.** The trigger lives in the host-owned `AGENTS.md`, and the installer
does not overwrite that file. An existing host keeps the old wording — which
makes an agent ask which role it is and stop after the brief — until it edits the
file by hand. The paragraphs to replace are quoted under **Upgrade notes**.

### Added

- `agents/prompts/assembly-log.md`: the table written to
  `.crew/tasks/<task>/assembly.md`, one row per role that acted — artifact,
  command, exit status, verdict. It is listed in `agents/prompts/README.md` and
  named in the host scaffold.
- One banner at each handoff: `[crew] <role> — <what it does> → <artifact>`, in
  the host scaffold and `agents/roles/README.md` § Saying who acted. The line is
  narration, not evidence: an exit status in it must come from a command that
  ran.
- `scripts/selftest.sh`: cases proving the hired `AGENTS.md` carries the entry
  rule, the Builder continuation, the banner and the assembly log, and no longer
  asks which role the agent is. Three more assert the catalog, the scaffold and
  the template ship.
- [`docs/decisions/0010`](./docs/decisions/0010-entry-rule-and-role-banners.md):
  the entry rule and role banners.

### Changed

- **Entry rule.** Every request goes through the Captain first. The agent no
  longer asks which role it is or waits to be told.
- **Continue rule.** The same session continues as Builder when the request asks
  for the change, instead of writing the brief and stopping. Stopping is now the
  fallback when the next role cannot start.
- **Inspector stays separate.** One session may be Captain and then Builder, and
  never Inspector for the change it wrote. `agents/roles/captain.md` and
  `agents/roles/README.md` no longer tell an agent to wait for the human to name
  its role, and no longer forbid the Captain from building once the brief exists.
- `agents/roles/builder.md`: a request that names the stack also approves that
  stack's scaffold dependencies, and the brief records them; anything beyond the
  scaffold is still a proposal (`docs/decisions/0003`).
- `agents/skills/wire-verify.md` and `docs/hiring.md` name the nested-package
  gap: `verify.sh` discovers tooling at the host root only, so a package in
  `my-app/` needs its own `scripts/verify.d/<name>.sh` or the gate proves nothing
  about it. `REQUIRE_TOOLING=1` closes only the "nothing ran" case.
- `docs/guardrails.md` §6 records the banner and the assembly log as
  **Documented**. `scripts/check-handoff.sh` reads the report's four slots and
  neither the banner nor the log, so neither is Enforced.
- `docs/context-budget.md` updates the measured counts: the scaffold 135 → 142
  lines of 200, the Captain's set 544 → 561 of 800, `docs/guardrails.md`
  203 → 213. The ceilings are unchanged.

### Upgrade notes

- Edit your `AGENTS.md` by hand; the installer does not rewrite it. Below, keep
  your own crew folder name if it is not `roleworks/`.
- Replace the paragraph that begins "**Take one role, and only that role.**" with:

  > **Every request goes through the Captain first.** The Captain is this
  > project's product owner: it agrees the scope with the human, writes the brief
  > and hands it on. Do not ask which role you are, and do not wait to be told.
  > Then read `roleworks/agents/roles/<role>.md` and do what it says. An agent
  > holds one role at a time and names each role it takes — never Builder with
  > Inspector.

- Replace the paragraph that begins "**Route the work; do not carry it.**" with:

  > **Route the work, then carry it on.** A request becomes a task brief, and each
  > step ends with the artifact the next role reads. When the request asks for the
  > change, the same session continues as Builder: read
  > `roleworks/agents/roles/builder.md` and build. If you cannot start the next
  > role in this session, write the artifact, give its path, and stop: the human
  > starts the next session with that path and the acceptance command. One session
  > never reaches Inspector for the change it wrote: the review starts fresh. An
  > agent that implements, tests and approves its own change has skipped the team,
  > and the Inspector's independence is the reason the team exists.

- After the paragraph that begins "Each handoff carries an artifact", replace the
  sentence "Skills are opt-in, not ambient" with a paragraph that keeps the banner
  and adds the log:

  > Say who acted in one line: `[crew] <role> — <what it does> → <artifact>`, for
  > example `[crew] Builder — src/auth (3 files) → build exit=0`. That line is
  > narration, not evidence: an exit status in it must come from a command that
  > ran. The same rows go in the assembly log,
  > `.crew/tasks/<task>/assembly.md` (`roleworks/agents/prompts/assembly-log.md`),
  > one row per role. Skills are opt-in, not ambient: load the skill named for the
  > task, and say which one you used in the final message.

- A new host gets all of this from `bash roleworks/scripts/hire.sh`; no edit is
  needed.
- Nothing else changes: `roster.conf` keys, roles, skills, commands and the check
  interfaces are the ones `0.10.0` shipped. There is no version file — the tag is
  the version.

## [0.10.0] — 2026-12-13

The project is now **Roleworks**. Only the names changed: the layout, the config
keys and the checks are the ones `0.9.0` shipped.

**Breaking.** The crew folder and the roster file are renamed, so a host moves
both in the same commit as the pin.

### Changed

- The project and its crew folder are **Roleworks** and `roleworks/`.
- The host roster is `roster.conf`. Its keys, schema, parser rules and validation
  are unchanged ([`docs/crew-config.md`](./docs/crew-config.md)).
- `crew_dir` defaults to `roleworks`, `scripts/hire.sh` writes `roster.conf`, and
  the block it appends to an existing `AGENTS.md` is marked
  `<!-- roleworks:begin/end -->`.
- `scripts/hire.sh` refuses a host it cannot hire correctly, and writes nothing
  in that case: a crew folder that is not a direct child of the project root, and
  an existing `scripts/verify.sh` it did not write. Before this, a host's own
  `verify.sh` was kept silently and the crew's checks never ran.
- The installer checks every write, prints the installed crew version, and runs
  `check-crew.sh` at the end, so a roster this crew cannot accept fails at the
  install instead of in the first gate run. The `roster.conf` it writes names the
  optional `stack_notes=` and `layout=` keys as comments.
- Task scratch lives at the host root: `.crew/tasks/<task>/`, git-ignored by one
  marked block the installer adds to the host's `.gitignore`. It used to live in
  `roleworks/.crew/`, inside vendor content that the guardrails call read-only.
- `agents/templates/AGENTS.host.md` gains a **First change** section and uses
  `<crew>` for the crew folder name, so a renamed crew folder no longer leaves a
  bare `roleworks` in the host's `AGENTS.md`. It also says how work moves: one
  role per session, the role named by the human, the artifact as the handoff, and
  no role doing another role's work.
- The bootstrap path names one gate command, `./scripts/verify.sh`; README and
  [`docs/hiring.md`](./docs/hiring.md) had mixed it with `bash scripts/verify.sh`,
  and the README's "rewrite every `<project>` placeholder" step is gone with the
  placeholders it named. The README also has a start-from-nothing block with
  `git init`.

### Upgrade notes

- Move the crew folder to `roleworks/` and rename the roster to `roster.conf`;
  otherwise `crew_dir` no longer resolves and the `crew` check fails. Re-run
  `bash scripts/verify.sh` after the move.
- An `AGENTS.md` that already carries the old marked block gets a second block on
  the next `hire.sh` run: replace the old one with the new one.
- `crew-local/`, the keys and the commands keep their names. No host-owned file
  changes format.
- Task scratch moved from `roleworks/.crew/` to `.crew/` at the host root. Move
  the folder if it holds work you want, and add the `.gitignore` block by hand if
  you hired before this version: `# roleworks:scratch`, then a `.crew/` line.

## [0.9.0] — 2026-12-12

The documentation release. Every page was rewritten for a first-time reader: what
the product is, how it works, how to use it, and where to go next. The version
now lives only in the tag.

**Breaking.** No file records the version, the `pin` check is gone, and a page
that treated a dirty crew folder as checked now states the consequence instead.

### Removed

- `.template-version`, the crew's own version file, and the `crew_version`
  comparison in the `crew` check. The checked-out tag is the version;
  `git -C roleworks describe --tags` names it.
- `scripts/check-pin.sh` and the `pin` check, with the `CREW_CLEAN` switch. A
  host's edits to the crew folder are its own business: moving the pin replaces
  tracked files, and nothing in the gate reads the pin.

### Changed

- `scripts/hire.sh` writes `roster.conf` without a version line and recognises a
  crew checkout by `CREW.md`; `scripts/check-crew.sh` accepts a legacy
  `crew_version` key and ignores it, so an existing roster keeps parsing.
- The pages that treated a dirty pin as a checked condition now state the
  consequence instead: an edit to a tracked file is replaced on the next pin
  move, and `crew-local/` is what survives it.
- No live page names a released tag. The quickstarts check out the latest tag
  through `git describe --tags`, the upgrade examples use a `<tag>` placeholder,
  and the release page uses `<version>`, so a release edits this file alone.
  Decision records and `docs/template-history/` keep the versions they recorded;
  they are history, not pointers.

### Documentation

- `README.md` is an introduction, not a catalog: what the crew is, how it works,
  how to hire it, how to use it, how to upgrade, and one table of links to the
  page that answers each question. The "What's in the box" inventory and the
  legacy-form walkthrough moved to `docs/hiring.md`.
- Every `docs/` page was shortened: headings lead with the answer, long
  parentheticals are cut, and detail already covered once is linked instead of
  restated. `CREW.md` keeps the same rules in fewer lines.
- `docs/context-budget.md` records the new measured line counts (Captain's set
  507 of the 800-line ceiling); the ceilings themselves are unchanged.

### Upgrade notes

- Nothing is required. Leave `crew_version` in `roster.conf` or delete it; both
  parse. `CREW_CLEAN` is ignored.
- Moving the pin is now `git -C roleworks fetch --tags` and `git -C roleworks
  checkout <tag>`: there is no second file to edit and no mismatch to fix.
- No host-owned file changes format. If you read the crew's own pages, they are
  shorter; the paths and commands they document are the same.

## [0.8.0] — 2026-12-12

The documentation release: the pages around the `0.5.0`–`0.7.0` checks now say
what the scripts do, and Scout's handoff is an artifact the handoff check
accepts. No check changed behavior.

### Added

- `agents/prompts/acceptance-report.md`: Scout's report template. It maps Ready
  to `Verdict: PASS`, Blocked to `FAIL` and Incomplete to `BLOCKED`, so the
  acceptance handoff carries the four slots `scripts/check-handoff.sh` reads.
- A **Hiring bar** section in every role file, as `agents/roles/README.md`
  already claimed.

### Fixed

- The documented pin command now sets `PROJECT_ROOT="$PWD"` in `docs/hiring.md`
  and the host scaffold. Run from a host root, the old form resolved the crew
  folder as the project and always reported `skipped`.
- The `0.7.0` upgrade note now says to set `crew_version=0.7.0`, like every
  earlier entry.
- The skip counts in `README.md` and `docs/guardrails.md` name all four checks a
  fresh crew checkout skips: `secrets`, `licenses`, `crew` and `pin`.
- The upgrade examples in `README.md` and `docs/hiring.md` use a `vX.Y.Z`
  placeholder instead of a tag that does not exist, matching `docs/releasing.md`.
- `docs/releasing.md` records that every release from `0.4.0` on was
  smoke-tested, and `agents/prompts/task-brief.md` no longer refers to a task
  list it does not contain.

### Upgrade notes

- Set `crew_version=0.8.0` in `roster.conf`; a mismatch still fails the `crew`
  check.
- Nothing else: no key, default, role or check changed behavior. A host that
  staffs `scout` now gets an acceptance report at
  `.crew/tasks/<task>/acceptance-report.md` instead of a verbal verdict; the
  template lives in the crew folder, so the host edits no file.

## [0.7.0] — 2026-12-12

### Added

- `scout`, the eighth role: a user acceptance tester that starts from a clean
  environment, follows the published setup as a first-time user, and returns a
  Ready / Blocked / Incomplete verdict before Dispatcher hands the release to the
  human owner. The installer's default roster includes it.

### Upgrade notes

- Set `crew_version=0.7.0` in `roster.conf`; a mismatch still fails the `crew`
  check.
- Nothing else is required: an existing roster without `scout` stays valid. Add
  `scout` to `roles=` in `roster.conf` to staff the new role.

## [0.6.0] — 2026-12-12

The documentation and evidence gap: how a harness loads the crew, how much each
role loads, and how a release is gated and tagged. No check changed behavior
except the installer's refusal message.

### Added

- `docs/harness-interop.md`: one row per harness family (Claude Code, Cursor,
  Codex CLI, Gemini CLI, a custom loop) — the file it loads, how the human passes
  the brief, how turns are counted, and how to make the Inspector read-only. One
  rule: the crew ships no harness file, so the host copies or links `AGENTS.md`
  when its harness reads another name.
- `docs/context-budget.md`: the always-loaded set per role with current line
  counts, the ceilings (scaffold 200 lines, Captain's set 800), and how to raise
  one. `scripts/selftest.sh` fails when either ceiling is exceeded.
- `docs/releasing.md`: the pre-tag gate, tag rules (annotated, never moved), the
  post-tag smoke test, and the honest answer to stale pins: no telemetry, the
  latest tag is the supported version.
- `docs/hiring.md` documents the monorepo limitation with both routes, and
  `scripts/selftest.sh` asserts the refusal names the worktree route.

### Changed

- `scripts/hire.sh` names the route for a project nested in a larger repository:
  hire at the repository root or in a worktree of the project, never from a
  subdirectory. The refusal itself is unchanged.
- `docs/hiring.md` names `docs/template-history/`, `.template-version` and
  `agents/templates/` as crew names kept for compatibility, linking
  `docs/compatibility.md`.
- `README.md`, `CREW.md`, `docs/hiring.md` and `docs/compatibility.md` link the
  new pages; the quickstarts move to `v0.6.0` and the upgrade example to
  `v0.7.0`.

### Upgrade notes

- Set `crew_version=0.6.0` in `roster.conf`; a mismatch still fails the `crew`
  check.
- Nothing else: no key, default, role or check changed. A host hired at a
  worktree root, or at its repository root, needs no edit; a host that hit the
  nested-project refusal finds its route in `docs/hiring.md`.
- Task artifacts, the model labels and the `pin`, `verify.d/` and `handoff`
  checks are as `0.5.0` shipped them.

## [0.5.0] — 2026-12-12

Closes the core gaps: the gate now reports a dirty or untagged crew pin, a host
can register its own checks, a green run names what it skipped, task artifacts
have a home, and a handoff report is checkable.

### Added

- `scripts/check-pin.sh`, run as the `pin` check: prints the crew folder's tag,
  names a dirty folder's changed paths (up to ten) and a HEAD that is not a tag,
  and reports `skipped` for a copied crew that has no pin. Exit `0` by default;
  `CREW_CLEAN=1` turns a dirty pin into a failure.
- `scripts/verify.d/*.sh`: the host's extension point. Name-ordered, each file
  its own check labelled `verify.d/<name>`, the same 0/3/failure contract, listed
  by `--list` and selectable with `--only verify.d/<name>`.
- `NOT PROVEN:` in the verdict: every skipped check is named before the summary,
  so a green run with missing scanners says so. `REQUIRE_SCANNERS=1` makes a
  skipped `secrets` or `licenses` scan fail instead.
- `scripts/check-handoff.sh <report>` enforces the four handoff slots (Verdict,
  command status, `Not run:`, artifact path), plus `agents/prompts/test-report.md`
  and `agents/prompts/review.md` as slot templates.
- `roster.conf` accepts optional `model.all` and `model.<role>` labels: one word,
  validated only for shape and an enabled role, copied by the Captain into the
  brief. The installer writes them commented out.
- `scripts/selftest.sh` gains an end-to-end fixture: hire into an empty repo, run
  the gate, add `src/`, then tighten the layout rule.

### Changed

- Task artifacts live in `<crew_dir>/.crew/tasks/<task>/` (`brief.md`,
  `test-report.md`, `review.md`), git-ignored and never committed. The Captain
  copies `agents/prompts/task-brief.md` instead of writing into it.
- `scripts/verify.sh` exports `PROJECT_ROOT` so every child check, scanner and
  extension script sees the root the run resolved.
- `docs/ci-contract.md` carries one environment-switch table
  (`REQUIRE_TOOLING`, `REQUIRE_SCANNERS`, `CREW_CLEAN`, `SCOPE_PATHS`) and the
  extension-point contract.

### Upgrade notes

- Set `crew_version=0.5.0` in `roster.conf`; a mismatch still fails the `crew`
  check.
- Nothing to do for the model labels: they are optional and the installer writes
  them commented out.
- `pin` can print a warning on the first run: a host that edited the crew folder,
  or pinned a branch, now sees it. Nothing fails unless `CREW_CLEAN=1` is set.
- A skipped `secrets` or `licenses` scan now also appears under `NOT PROVEN:`.
  Set `REQUIRE_SCANNERS=1` in the pipeline when a skip must fail the build.
- Task scratch belongs in `roleworks/.crew/tasks/<task>/`; it is git-ignored
  and lost on a clone, so a decision that must survive goes in `docs/decisions/`.

## [0.4.0] — 2026-12-12

The first release. The hire direction, the installer and the call-sign roles are
a dated version rather than unreleased work on `master`, the project's own gate
is green again, and the host-facing prose matches what the scripts do.

### Added

- `scripts/hire.sh`: the one-shot installer. It writes `roster.conf` and
  `scripts/verify.sh` once and never overwrites either, writes `AGENTS.md` when
  it is absent and appends a marked block when it exists, makes no commit and
  needs no network; `--dry-run` prints the plan and writes nothing. The manual
  equivalent is documented in `docs/hiring.md`.
- `roster.conf` accepts an optional `layout=` list: a host that sets it requires
  every listed path to exist and every top-level folder to be listed; with the
  key unset, an unlisted top-level folder is a notice. Crew mode stays strict in
  both directions. Schema: `docs/crew-config.md`.
- `scripts/check-crew.sh --print <key>`: one effective config value for other
  scripts, so `check-docs.sh` and the host wrapper no longer carry parsers of
  their own.
- `docs/hiring.md`, `docs/contributing.md` and `docs/compatibility.md`: what a
  host gets and owns, how to report a crew bug without editing the crew, and what
  a version number promises.

### Changed

- Roles are named by call sign — `captain`, `builder`, `gauntlet`, `inspector`,
  `sentinel`, `scribe`, `dispatcher` — with the craft kept as the role's
  description (`docs/decisions/0008`). The role files, the skill `owner:`
  headers and the catalog all use the call signs; the Inspector floor keeps its
  meaning (`builder` requires `inspector`).
- The documentation describes a crew **hired** into a host as a pinned
  `roleworks/` folder (`docs/decisions/0009`), not a template to copy. The
  README, `CREW.md` and `docs/architecture.md` lead with the pin, not a clone.
- The crew repository no longer ships `src/` or `tests/`. A host owns both, and
  the crew's `verify.sh` discovers the host's tooling from the host root.
- `agents/skills/bootstrap-project.md` is retired: it installed a copy of the
  template into an empty project, and `scripts/hire.sh` replaces it. A first
  project now starts at `choose-stack`.
- `scripts/check-docs.sh` builds one file list for its link and reference scans
  from `git ls-files --cached --others --exclude-standard` inside a worktree, so
  git-ignored scratch is skipped and a document written but not yet staged is
  still checked; outside a worktree it falls back to `find` with the same skips.
- The stale-reference rule is narrowed to the shape it was written for: a line
  that names `TEMP-CHECKLIST.md` or `TEMP-REVIEW-ACTIONS.md` and also carries a
  bare item ID fails; a bare item ID with no checklist name is a warning, and a
  plain filename mention is allowed.
- `scripts/verify.sh` strict-mode messages name a file that exists where the run
  happens — `CREW.md` in the crew, `AGENTS.md` and the host wrapper at a host
  root — through one helper, so the branches cannot drift apart.
- The host-file table lives once, in `docs/hiring.md`; `README.md` and
  `CREW.md` carry a summary and a link instead of a second copy.

### Deprecated

- Cloning the crew repository *inside* a host, and copying the whole tree into an
  empty project. Both keep working for existing hosts; neither is documented as a
  way to hire (`docs/hiring.md` § Legacy forms).

### Fixed

- The overwrite claim now matches the installer, in `README.md`,
  `docs/hiring.md`, `docs/architecture.md`, `scripts/hire.sh` and this file:
  `roster.conf` and `scripts/verify.sh` are written once, `AGENTS.md` is appended
  to when it already exists.
- The block `hire.sh` appends sends a host agent to `AGENTS.md`, `roster.conf`
  and the crew's `docs/hiring.md`; it no longer points at `CREW.md`, the crew's
  own maintenance contract, which a host does not read.
- `bash scripts/check-docs.sh` exited 1 on a clean tree whenever git-ignored
  scratch mentioned a bare item ID, so the project's own gate was red. It now
  reads the worktree's file list, and only the retired-checklist shape fails.
- `docs/template-history/` is crew-internal and stays. The 0.1.0 and 0.2.0
  upgrade notes told a copy-era adopter to remove it; corrected in place below.

### Upgrade notes

- Set `crew_version=0.4.0` in `roster.conf`: it must equal the crew folder's
  `.template-version`, and a mismatch fails the `crew` check.
- Layout enforcement is looser by default in host mode: an unlisted top-level
  folder now prints a notice instead of failing `check-docs.sh`. To keep the
  previous rule, list every top-level folder in `layout=` in `roster.conf`
  (`layout=src tests`, and so on); every listed path must then exist.
- Rename the values in `roster.conf`: `roles=`, every `skills.<role>` key, and
  any overlay skill's `owner:` line. The old craft names are gone, so a stale
  roster fails the `crew` check rather than silently staffing nobody.
- Nothing else is renamed: `.template-version`, `agents/templates/` and
  `docs/template-history/` keep their names. The first two are crew-internal; a
  host acts on `crew_version` in `roster.conf`.
- `hire.sh` is optional for an existing host. It writes only what is absent and
  appends a marked block to an existing `AGENTS.md`; `--dry-run` shows which.
- `docs/template-history/` still uses the old craft names; it is history and
  needs no edit.

## [0.3.0] — 2026-12-10

Only the names changed: the layout, the config keys and the checks are the ones
`0.2.0` shipped. Entries below use the current names throughout: each records
what that version's work added, and no tag was ever created under any of them.

### Changed

- The crew folder is `roleworks/`.
- The host roster is `roster.conf`. Its keys, schema, parser rules and validation
  are unchanged (`docs/crew-config.md`).
- `crew_dir` defaults to `roleworks`, and `crew_version` must equal
  `.template-version`, now `0.3.0`.

### Upgrade notes

No released version precedes this one: the tag is still the owner's gate, and no
earlier name was ever tagged. If you are tracking the working tree, set
`crew_version=0.3.0` in `roster.conf` and re-run `./scripts/verify.sh`; a
`crew_version` that disagrees with `.template-version` fails the `crew` check.

## [0.2.0] — 2026-12-10

The crew can now live inside an existing project as a `roleworks/`
subfolder instead of replacing that project's tree. Submodule, clone and plain
copy all use the same layout and the same commands.

### Added

- `roster.conf`: the host's roster — `crew_version`, `crew_dir`,
  `overlay_dir`, `roles`, `skills.<role>`, `skills.all`, `stack_notes`,
  `max_attempts`, `max_turns`. Schema and parser rules: `docs/crew-config.md`.
- `scripts/check-crew.sh`, wired into `verify.sh` as the `crew` check. It
  validates the roster and fails, naming the line, on a missing role, skill or
  stack note, a skill whose owner header names another role, `implementer`
  without `reviewer`, a limit above 3 attempts or 40 turns, a `crew_version`
  that disagrees with the crew's `.template-version`, an unknown or duplicate
  key, and a malformed or non-local value. Existing CI gains the check without
  any change: no config reports `skipped` (exit 3), and a skip is never a pass.
- `agents/templates/`: `AGENTS.host.md`, the host's contract, and
  `verify.host.sh`, the host's thin `scripts/verify.sh` wrapper.
- A machine-readable header block at the top of every `agents/skills/*.md`,
  declaring the owning role and the stacks it applies to. The human catalog
  stays in `agents/skills/README.md`.
- `agents/skills/stacks/python.md`: the Python commands `verify.sh` already
  discovers (`ruff check .`, `mypy .`, `pytest -q`, `pip-licenses`). No skill
  has been run on Python, so the catalog marks every skill `Draft` for that
  stack; only Node is proven (`docs/decisions/0005`).

### Changed

- The crew's contract is `CREW.md`, not `AGENTS.md`, and a crew checkout ships
  no `AGENTS.md`. A host's root `AGENTS.md` is therefore the only contract
  loaded, and a nested file can no longer override it.
- Every script resolves `PROJECT_ROOT` (the environment wins, else the parent of
  the script folder) and runs git as `git -C "$PROJECT_ROOT"`, so the checks act
  on the host from a subfolder, a clone, a copy or a submodule.
- The roster drives staffing and skills: there is no fixed seven-role team. The
  Orchestrator reads the config first, resolves `skills.<role>` plus
  `skills.all` with overlay precedence, and names them in the brief's new
  **Skills** section. The Reviewer floor still applies.
- `check-docs.sh` has crew and host modes; `verify.sh` derives the mode and runs
  `selftest.sh` only in crew mode, so a host never wires in the crew's own
  regression suite.
- `TEMP-CHECKLIST.md` and `TEMP-REVIEW-ACTIONS.md` moved to
  `docs/template-history/`; generated directories (`__pycache__`, `.venv`,
  caches, `node_modules`) no longer count as project layout.

### Upgrade notes

A copy of 0.1.0 is a repository root; 0.2.0 is a crew a host keeps in a subfolder.
Moving a copy forward:

1. Write your root `AGENTS.md` from `agents/templates/AGENTS.host.md`. The crew's
   old `AGENTS.md` is now `CREW.md` — rename it rather than keeping two
   contracts in one tree.
2. Move the crew into `roleworks/` (submodule, clone or copy; commands in
   `README.md`). Keeping it at the repository root still works and still runs:
   the checks are project-root aware either way.
3. Add `roster.conf` with `crew_version=0.2.0` and your roster.
4. If the crew moved, replace the root `scripts/verify.sh` with
   `agents/templates/verify.host.sh`; the crew's own scripts now live under
   `roleworks/scripts/`. A root-layout copy needs no change here.
5. [Corrected 2026-12-12] The retired `TEMP-CHECKLIST.md` and
   `TEMP-REVIEW-ACTIONS.md` moved under `docs/template-history/`; leave that
   folder in place. It is crew-internal history, never read or edited by a host.
6. Re-run `./scripts/verify.sh`. The new `crew` check reports `skipped` until a
   config exists, and `--list` now includes `crew`.

Submodule and clone adopters upgrade by moving the pin: check out the new tag,
bump `crew_version` to match `.template-version`, re-run `verify.sh`, commit the
pointer.

## [0.1.0] — 2026-12-09

First published version.

### Fixed

- `scripts/check-licenses.sh` now reads SPDX expressions with the correct
  precedence (`WITH` > `AND` > `OR`) and honours parentheses. Before this, an
  `AND` expression whose copyleft term came last was allowed.
- `scripts/check-scope.sh` defaults to the merge base with `origin/master`
  instead of plain `master`, fails loudly when the base is `HEAD` and the tree
  is clean, and matches non-ASCII filenames on their real path.
- `scripts/verify.sh` counts skipped checks in its summary line instead of
  printing "All N check(s) passed." while scanners were skipped.

### Added

- `scripts/selftest.sh`: regression tests for the checks above, run by
  `verify.sh`.
- `scripts/check-docs.sh`: relative links, ADR index, role and skill catalogs,
  the `AGENTS.md` layout, and stale cross-references.
- `verify.sh --list` and `verify.sh --only <check>`.
- `LICENSE` (MIT), `CHANGELOG.md`, and `.template-version`.

### Changed

- Strict mode (`REQUIRE_TOOLING=1`) now requires a test check, not just lint or
  typecheck.
- Reviewer independence is labeled `Documented`; no executable workflow exists.
- Template-construction briefs moved to `docs/template-history/`, which stays:
  the folder is crew-internal history (corrected in 0.4.0).

### Upgrade notes

- Re-run `./scripts/verify.sh`; the summary now names skipped checks.
- If you set `SCOPE_PATHS`, run the scope check on a task branch or pass
  `SCOPE_BASE=<sha>`; a clean tree at the base now fails instead of passing.
- [Corrected 2026-12-12] `docs/template-history/` and the retired
  `TEMP-CHECKLIST.md` / `TEMP-REVIEW-ACTIONS.md` are crew-internal history and
  stay where they are. A host never edits the crew folder, so the folder is
  left untouched.
