# CREW.md

The contract for any AI agent working on **Roleworks** itself — the crew, not a
project that hires it. Read this first, then [`README.md`](./README.md) and
[`docs/guardrails.md`](./docs/guardrails.md).

It is not a host's contract. A project that hires the crew keeps its own
`AGENTS.md` at its root, written by `scripts/hire.sh` from
`agents/templates/AGENTS.host.md`, and that is the only contract an agent loads
there. This repository ships no `AGENTS.md`, so a crew checkout can never
override the host's.

## What this repository is

A library a host hires, not an application. It ships the parts of working with AI
agents that are expensive to retrofit:

- a written contract with explicit boundaries and a definition of done,
- guardrails with named enforcement levels (`docs/guardrails.md`),
- a role catalog so agents are staffed deliberately (`agents/roles/`),
- skills that agents pull in on demand (`agents/skills/`),
- a one-shot installer for the host's files (`scripts/hire.sh`),
- knowledge that survives context loss (`docs/`), and
- one command every agent runs before saying "done" (`scripts/verify.sh`).

Keep the crew generic. Host facts belong in the host's own `docs/` or its
`crew-local/` overlay, never in the crew's defaults.

## Scope

The crew is stack-free: no product code, no `src/`, no `tests/`, no build tool.
Each host chooses its own stack and keeps the single source of truth in its own
`docs/architecture.md`. A change that only makes sense for one host belongs in
that host's overlay.

## Layout

```
.
├── CREW.md          # this contract; crew maintenance only
├── README.md        # overview and the hire quickstart
├── CHANGELOG.md     # host-facing changes: what a host does when it moves the pin
├── LICENSE          # MIT
├── docs/            # durable knowledge: hiring, guardrails, config, conventions, ADRs
├── agents/          # roles, skills, prompts, workflows, host templates
└── scripts/         # verify, hire, selftest and the individual checks
```

Every path above exists; `check-docs.sh` fails if a top-level path is missing or
unlisted. A hired project keeps a smaller root: `AGENTS.md`, `roster.conf`,
`skills.conf`, a thin `scripts/verify.sh`, the pinned `roleworks/` folder and an
optional `crew-local/` overlay. Who owns each, and what an upgrade does to it:
`docs/hiring.md` § What you own.

Placement rules:

- Scripts in `scripts/`; durable knowledge in `docs/`; agent assets in `agents/`.
- No product code or product tests. `src/` and `tests/` belong to the host, and
  `verify.sh` discovers the host's tooling from the host root.
- Anything an agent needs to repeat goes in `agents/skills/`, not in chat.
- A file the installer writes into a host ships in `agents/templates/`.
- Anything an agent must never get wrong goes in `docs/guardrails.md` and, where
  possible, into `scripts/verify.sh`.
- Decisions with no cheap reversal go in `docs/decisions/` as
  `NNNN-short-title.md` with Context / Decision / Consequences.
- Every new top-level path gets a line here and in `README.md` in the same change.

## Commands

Only one command is guaranteed to exist. Run it before claiming work is done:

```bash
./scripts/verify.sh
```

It discovers configured tooling (package.json scripts, pyproject, Makefile, Go,
Cargo) and runs the applicable lint / typecheck / test steps, keeping going after
a failure. With nothing configured it says so and exits 0.

**The crew ships no pipeline.** A pipeline is checkout, then
`bash ./scripts/verify.sh` at the host root; the exit status is the gate. Do not
add `.github/`, `.gitlab-ci.yml`, `azure-pipelines.yml`, `buildspec.yml` or a
`Jenkinsfile` here. Contract: `docs/ci-contract.md`.

| Task | Command |
| --- | --- |
| Verify | `./scripts/verify.sh` |
| Verify (strict) | `REQUIRE_TOOLING=1 ./scripts/verify.sh` |
| Verify one check | `./scripts/verify.sh --only test` |
| List checks | `./scripts/verify.sh --list` |
| Check scope | `SCOPE_PATHS="src/ tests/" ./scripts/verify.sh` |
| Check licenses | `./scripts/check-licenses.sh` |
| Check docs | `./scripts/check-docs.sh` |
| Check crew config | `./scripts/check-crew.sh` |
| Check a handoff report | `./scripts/check-handoff.sh <file>` |
| Check task attribution | `./scripts/check-task.sh` |
| Check closeout | `./scripts/check-closeout.sh [task]` |
| Export a closeout report | `./scripts/export-report.sh <task>` |
| Self-test | `./scripts/selftest.sh` |
| Install scanners (host-run) | `./scripts/install-scanners.sh` |
| Install git hook | `./scripts/install-hooks.sh` |
| Hire into a host (dry run) | `PROJECT_ROOT=<host> ./scripts/hire.sh --dry-run` |

Format, lint, typecheck and test commands are the **host's**. `REQUIRE_TOOLING=1`
makes a run with no project check fail; `REQUIRE_SCANNERS=1` does the same for a
skipped secrets, secrets-history or license scan (this warning release warns
without failing by default; strict becomes the default next minor unless
`ALLOW_SKIPPED_SCANNERS=1` is set). `scripts/install-scanners.sh` installs the
pinned scanner when the host runs it; `hire.sh` never does. A toolchain the crew
does not discover is
registered in the host's `scripts/verify.d/*.sh` (name order, exit 0 ok / 3
skipped / anything else failed), never by editing the wrapper.

## Working as a team

Agents are staffed by role from the project's `roster.conf` (`roles=`), with
skills enabled in `skills.conf` (`<name>=on`). Do not take a role you were not
given; request a handoff instead. The role floor holds
whatever the config says: an Inspector whenever a Builder is enabled, and never
the author of the change. Every prompt is a task, a question and a one-line fix
included; there is no size exemption, and the brief is open before the first edit.

```
Captain → Builder → Gauntlet → Inspector → Scout → (human gate) → Dispatcher
```

Sentinel and Scribe join when the change touches security or docs; Scout walks
the documented journey when a release changes setup, onboarding or a user-facing
workflow. The human owner controls publishing.

- The **Captain** owns scope: it says what is in and out of the task.
- The **Inspector** must not be the agent that wrote the change.
- Each handoff carries an artifact: plan, build report, test report or review
  notes. Sentinel writes `sentinel-report.md`; Scout writes
  `acceptance-report.md`; the Captain closes with `report.md`.
- The **Captain** opens the review after the build and closes the task after
  Inspector: in one step it writes `.crew/tasks/<task>/report.md` and records
  `ACCEPTED`, `CHANGES REQUESTED` or `BLOCKED` as the closing row of
  `.crew/tasks/<task>/assembly.md`, then runs `scripts/check-closeout.sh`. A
  clean committed worktree without that report is still an open task.
- **Sessions:** Captain, Builder and Gauntlet may share one session. Inspector,
  Sentinel and Scout require a fresh session and are never the author; Scout
  also starts from a clean environment. Scribe may share with Builder with
  explicit file ownership. Freshness is a protocol requirement that no command
  can prove.
- **Handoff fallback:** if the harness cannot start a fresh session for
  Inspector, Sentinel or Scout, write one pending handoff per role under
  `.crew/tasks/<task>/handoffs/<NN>-<role>.md` from
  `agents/prompts/session-handoff.md`, mark the task incomplete, and print the
  `[crew] INCOMPLETE — N handoff(s) pending...` banner. The user forwards the
  file's prompt to a fresh session; it clears the handoff only after producing
  its artifact and passing `check-handoff.sh`. A pending handoff fails closeout.
- Reports use the evidence table (`Check | Status | Evidence | Coverage
  boundary`) with statuses exactly `Passed`, `Failed` or `Skipped`, state what a
  check establishes and its coverage limit beside the verdict, and never omit a
  failed first run.
- Skills are opt-in: the Captain names them in the brief's **Assigned roles**
  and **Skills** sections for assigned roles only; load the ones named for your
  role and say which you used.
- **Mid-task checks:** full `./scripts/verify.sh` is the completion gate. While a
  task is open beyond the brief, its `closeout` check fails by design; run
  targeted checks (`./scripts/verify.sh --only test`, etc.) and reserve full
  verify for closeout.

## Guardrails (summary)

Full model and enforcement levels: `docs/guardrails.md`.

- **Stay in scope.** Unrelated cleanup is a separate request.
- **Stay inside the repository.** No reads or writes outside it unless given an
  exact path.
- **No unrequested expansion.** No new dependencies, services or infrastructure.
- **No secrets in the repo.** Use `.env` (git-ignored); document keys in
  `.env.example`.
- **No history surgery.** No force-push, rebase-rewrite or deleting others' work
  without explicit instruction.
- **Never claim a check you did not run.** Report failures and skips plainly.
- **The pin is the version.** Prefer the overlay to editing the crew folder.
- **Respect the tool-use and cost limits** in `docs/guardrails.md` §8: which
  commands are pre-approved, and the attempt and turn caps. Stop and escalate
  rather than exceed them.
- **Human gate before irreversible external effects** — deploys, pushes to shared
  branches, publishing, migrations against real data, spend.

## Conventions

- Prefer editing existing files; keep the tree flat until a module needs its own
  directory.
- **One-line commits, no authorship.** `type: imperative summary` and nothing
  else: no body, no footers, no `Co-Authored-By`, no "Generated with" trailer.
  Rationale belongs in the diff, the docs it changes, and the PR text. Prefixes:
  `feat:`, `fix:`, `docs:`, `chore:`, `test:`, `refactor:`.
- Do not commit generated artifacts, build output, dependencies or local env files.
- `.editorconfig` is authoritative for whitespace.

## Definition of done

An agent may call a task done only when all of the following hold:

1. The change matches the request — nothing extra was added "while in there".
2. `./scripts/verify.sh` passes, or the failure is reported explicitly.
3. New behavior has a test once a runner is configured.
4. Guardrails were not weakened silently: a changed guardrail is called out and
   justified in the final message.
5. `docs/` and this file are updated if the layout, commands, roles or invariants
   changed.
6. The final message states what was checked, what was not, and any assumption made.
7. The task is recorded under `.crew/tasks/<task>/`: `brief.md`,
   `build-report.md` (`test-report.md` when Gauntlet ran, `sentinel-report.md` /
   `acceptance-report.md` when staffed), `review.md` by an author other than the
   Builder, `report.md`, and the Captain closing row in `assembly.md` written in
   the same step. Every handoff is cleared and `scripts/check-closeout.sh` exits
   0 (or is skipped only when no task scratch exists). A change with no review or
   no closeout report is open, not done.
