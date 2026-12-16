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
  file outside the list. Not labeled Enforced, because unset disables the check.*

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
- **Secret scanning.** gitleaks, preinstalled only; `skipped` when absent, never
  `pass` ([`decisions/0002`](./decisions/0002-secret-scanning.md)). — *Enforced
  when gitleaks is installed: `verify.sh` scans the working tree and fails on a
  finding. History scanning is a separate release/CI step.*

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

### 5. Verification

- **One entry point.** `./scripts/verify.sh` must pass before "done". — *Enforced*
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
  under `NOT PROVEN:` before the summary. `REQUIRE_SCANNERS=1` turns a skipped
  `secrets` or `licenses` scan into a failure. — *Enforced by `scripts/verify.sh`*
- **Work in your own files, not in the crew folder.** The pinned folder is vendor
  content: an edit to a tracked file is replaced on the next pin move, while
  `crew-local/` survives it. — *Advisory: nothing checks it*
- **Verification stays proportional** to the change. — *Advisory*
- **Pre-commit hook running `verify.sh`.** — *Enforced once installed (opt-in):
  `./scripts/install-hooks.sh`. Bypassable with `git commit --no-verify`.*

### 6. Knowledge

- **Decisions are recorded** in `docs/decisions/` when reversal is expensive. —
  *Documented*
- **Docs change with the code** they describe. — *Documented*
- **Handoffs carry artifacts**, never verbal summaries. — *Documented*
- **Task artifacts have one home:**
  `.crew/tasks/<task-id>/` at the host root holds `brief.md`, `build-report.md`,
  `test-report.md`, `review.md`, `acceptance-report.md` and the `assembly.md`
  log. The templates in `agents/prompts/` are read-only input: copy them, never
  edit them in place. —
  *Documented. `.crew/` is scratch: it survives context loss on one machine, not
  a clone, and `git clean -xdf` deletes it. Durable decisions go to
  `docs/decisions/`.*
- **The handoff banner names the actor:** one line per handoff,
  `[crew] <role> — <what it does> → <artifact>`, with the same rows in
  `.crew/tasks/<task>/assembly.md`. An exit status in either is copied from a
  command that ran in that session, and neither replaces the report's `exit=`
  line. — *Documented. `scripts/check-handoff.sh` reads the report's four slots;
  it does not read the banner or the log, so this is not Enforced.*
- **Handoff slots are fixed:** `Verdict:` (PASS, FAIL or BLOCKED), a command
  status (`exit=<n>`, `exit <n>` or `Exit status: <n>`), a `Not run:` or
  `Not checked:` line, and an artifact path (`.crew/tasks/<task>/<file>`). —
  *Enforced for the report shape by `scripts/check-handoff.sh <report>`, which
  names every missing slot. Whether a report was written at all stays
  Documented.*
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
- **Inspector is not the author.** — *Documented. No command proves who wrote a
  change; the human gate is the enforcement.*
- **The Captain assigns the roles.** A request enters through the Captain, and
the human does not name the role; an agent does not self-promote. One session may
act as Captain and then Builder for the same request. It may not act as Inspector
for a change it wrote. — *Documented*
- **The Captain opens and closes the review.** After the build the Captain hands
the brief and the reports to Inspector; after the review the report comes back to
the Captain, who records `ACCEPTED`, `CHANGES REQUESTED` or `BLOCKED` as the
closing row of `assembly.md`. A task with no `review.md`, or with changes
requested and no next pass, is open. — *Documented. `check-handoff.sh` checks a
report's shape; the closing row is not observable.*
- **Skills are named** in the final report when used. — *Advisory*
- **Roles come from the config.** `roles=` in `roster.conf` names the staffed
  team, and `skills.conf` toggles which available skills they may use; a skill
  is available only to roles its `owner:` header names or `any`. Sentinel sees
  every dependency, secret or configuration change when enabled; Scribe, Scout
  and Dispatcher are invoked per task. — *Documented. Skill files and headers are
  checked by `scripts/check-crew.sh`; whether the Captain assigns only matching
  skills is not observable.*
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
`licenses` and `crew` as `skipped`; a fresh host skips more. `verify.sh` prints
those names under `NOT PROVEN:`, and `REQUIRE_SCANNERS=1` turns them into
failures where the pipeline needs proof.

Accepted gaps, each naming who closes it:

- No pipeline runs `verify.sh` automatically: "enforced" means "enforced when
  run", or when the opt-in pre-commit hook is installed. Adapters belong to the
  host ([`ci-contract.md`](./ci-contract.md)).
- License checking covers Node out of the box; Go, Python and Rust need their
  checker installed or report `skipped`. A polyglot project needs every checker.
- Cost and rate limits (§8) are harness settings, not repository checks.
- Diff scope is opt-in by design: with `SCOPE_PATHS` unset, no paths are checked.
  The base defaults to the merge base with `origin/master`, and a clean tree at
  the base fails loudly instead of passing vacuously.
- The task gate sees the working tree, not history or chat: a committed change
  with no brief passes, a clean CI checkout has nothing to attribute, and a brief
  written after the edit still counts. `check-task.sh` closes the common bypass,
  not every one.

## Changing a guardrail

1. Propose the change and state which rule it affects.
2. If weakening, explain why and what replaces the protection.
3. Update this registry in the same commit; leave no stale levels.
4. The human approves any change to an *Enforced* rule.
