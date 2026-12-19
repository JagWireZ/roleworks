# Hiring the crew

The whole host story: what you get, how to pin it, what you own and how to
upgrade. Decisions behind it: [0007](./decisions/0007-crew-as-subfolder.md) (the
crew is a folder) and [0009](./decisions/0009-hiring-as-a-pinned-crew.md) (a host
hires a pinned crew).

## What you get

- A contract for the agent team: roles, scope, handoffs and a definition of done.
- Guardrails, each with a named enforcement level ([`guardrails.md`](./guardrails.md)).
- Staffed roles with call signs ([`agents/roles/`](../agents/roles/)) and a
  skills library loaded on demand ([`agents/skills/`](../agents/skills/)).
- One command every agent runs before saying "done", plus the checks behind it —
  including a `task` check that fails a host whose tracked files differ from
  `HEAD` with no open brief, and a `closeout` check that fails an open task
  whose Captain closing row, `report.md`, handoffs or export are missing
  ([`guardrails.md`](./guardrails.md) §6–7).
- An installer that writes the host-owned files once, plus an optional CI
  adapter when asked.

No product code, stack, datastore or pipeline. Those are yours; the crew ships
host-owned CI adapter templates under `agents/templates/ci/` and never runs them
from its own folder.

## Pin it

A submodule pinned to a tag is the way to hire. The pin is the version, and
moving it is the upgrade.

```bash
cd my-project
git submodule add https://github.com/JagWireZ/roleworks.git roleworks
git -C roleworks checkout "$(git -C roleworks describe --tags --abbrev=0)"
bash roleworks/scripts/hire.sh
./scripts/verify.sh
```

`./scripts/verify.sh` is the documented form; `bash scripts/verify.sh` is the
same command, for a copy that lost the executable bit.

Delegation to worker sub-agents is off by default per role, capped at three
workers and documented in [`delegation.md`](./delegation.md); workers are not
roles and never replace the Inspector.

`hire.sh` writes five host-owned files by default and stops; optionally it writes
one CI adapter file when `--with-ci` is passed. `--crew minimal` selects the
three-role preset and `--product-paths "src/ tests/"` records product paths when
creating `roster.conf` (both opt-in; see [`minimum-crew.md`](./minimum-crew.md)):

| File | What it is |
| --- | --- |
| `AGENTS.md` | The contract agents load, from `agents/templates/AGENTS.host.md` |
| `roster.conf` | The roster: roles, stack notes, layout, limits ([schema](./crew-config.md)) |
| `skills.conf` | Skill toggles: `<name>=on|off` for each available skill ([schema](./crew-config.md)) |
| `scripts/verify.sh` | Thin wrapper around the crew's gate |
| `.gitignore` | One marked block that ignores task scratch (`.crew/`) |
| `.github/workflows/verify.yml` or `.gitlab-ci.yml` | Optional, only with `--with-ci github\|gitlab`, from `agents/templates/ci/` |

`roster.conf`, `skills.conf` and `scripts/verify.sh` are written only when absent
and never overwritten; `AGENTS.md` is written when absent, or a marked block is appended to
an existing one; `.gitignore` gets the block once. No commit, no network, no
writes inside the crew folder. `--dry-run` prints the plan (including the CI path
when `--with-ci` is given) and writes nothing.

`--with-ci github` copies `agents/templates/ci/verify.github.yml` to
`.github/workflows/verify.yml`; `--with-ci gitlab` copies
`agents/templates/ci/verify.gitlab-ci.yml` to `.gitlab-ci.yml`. Without the flag
nothing CI-related is written and the installer prints the manual copy step. An
existing identical file is kept (`exit 0`); a different existing file is refused
before anything is written. After installing the adapter, set the required status
check with the checklist in [`branch-protection.md`](./branch-protection.md).

For a lighter start, `--crew minimal` writes `roles=captain builder inspector`
(never the default; the Inspector floor and five human gates remain, but there
is no separate Gauntlet test report — see [`minimum-crew.md`](./minimum-crew.md)).

It refuses a host it cannot hire correctly, and writes nothing in that case:

- a folder that is not a git worktree root (see the nested-project routes below);
- a crew folder that is not a direct child of that root, because the wrapper
  looks for `<project>/<crew folder>/`;
- an existing `scripts/verify.sh` it did not write — your own checks belong in
  `scripts/verify.d/`, and the installer says so instead of leaving a wrapper
  that never runs the crew's checks.

Every write is checked, so a read-only folder stops the run with exit `1`. When
the crew ships `check-crew.sh`, the installer runs it at the end: a roster this
crew cannot accept fails at the install, not in the first gate run.

Commit `.gitmodules`, the `roleworks` gitlink, `scripts/verify.sh`, `AGENTS.md`,
`roster.conf` and `skills.conf` together: a pin without the wrapper and the
contract fails its first `verify.sh` run.

### Without submodules

```bash
git clone --depth 1 https://github.com/JagWireZ/roleworks.git /tmp/roleworks
rm -rf /tmp/roleworks/.git
cp -R /tmp/roleworks my-project/roleworks
bash my-project/roleworks/scripts/hire.sh
```

A copy is ordinary host content: there is no pin to move. Upgrade by replacing
the folder from a tagged checkout and re-running `./scripts/verify.sh`.

### A project inside a larger repository

`hire.sh` writes only at a git worktree root, so it refuses a subdirectory. Two
routes:

- **Hire at the repository root.** The crew sits beside the project subtree and
  `layout=` names the folders you enforce. The contract then covers the whole
  repository.
- **Hire in a worktree of the project's own repository:**

  ```bash
  git worktree add ../app-hire chore/hire-crew
  PROJECT_ROOT=../app-hire bash ../app-hire/roleworks/scripts/hire.sh
  ```

  Commit the written files from that worktree. A project with no repository of
  its own needs one first.

### Legacy forms

Cloning the repository *inside* the host records an embedded repository, which
looks like a submodule without being one; it is no longer documented. The `0.1.0`
copy-the-whole-tree model is retired ([0009](./decisions/0009-hiring-as-a-pinned-crew.md)).
Both keep working for existing hosts; the changelog says what moving forward
involves.

## What you own

The canonical ownership table. Other pages summarize and link here.

| Path | Owner | Rule |
| --- | --- | --- |
| `AGENTS.md` | you | The only contract an agent loads here. Rewrite the project-specific parts. |
| `roster.conf` | you | The roster. Edit roles, stack notes, layout and limits ([schema](./crew-config.md)). |
| `skills.conf` | you | The skill toggles. Set each available skill `<name>=on|off`; missing is off ([schema](./crew-config.md)). |
| `scripts/verify.sh` | you | The wrapper. Keep it thin; your own checks go in `scripts/verify.d/`. |
| `scripts/verify.d/` | you | Optional checks, one `*.sh` per check, name-ordered. Exit `3` when a tool is absent, never `0`. |
| `.github/workflows/verify.yml` or `.gitlab-ci.yml` | you | Optional CI adapter, copied by `hire.sh --with-ci` from the crew's `agents/templates/ci/`; never run from inside the crew folder. Pair it with the required check in [`branch-protection.md`](./branch-protection.md). |
| `.github/CODEOWNERS` (or provider path) | you | Optional owner map from `agents/templates/CODEOWNERS.host` covering acceptance tests, `scripts/`, CI config, `roster.conf` and `AGENTS.md`. When present, `verify.sh` runs `scripts/check-ownership.sh` (`ownership`); hosts without it are not failed by default. |
| `REVIEW.md` | you | Optional review policy from `agents/templates/REVIEW.host.md` (never auto-overwritten). Defines failure, file:line findings and the five-nit cap; used when `review_by_risk=on`. |
| `tests/acceptance/` | you | Acceptance tests are written first and reviewed by a human; see the harness deny recipe in [`harness-interop.md`](./harness-interop.md). |
| `roleworks/` | vendor | Read it; never edit it. A tracked file you edit is replaced on the next pin move. |
| `crew-local/` | you | Optional overlay at crew-relative paths. A name in both resolves to the overlay. |
| `.crew/` | you | Task scratch at the root, git-ignored by the block `hire.sh` writes and never committed: briefs, reports, closeout `report.md`, handoffs and the assembly log. Durable decisions go in `docs/decisions/`. |
| `docs/reports/` | you | Optional durable host-owned export of a task's closeout report at `docs/reports/<task>.md`, written by `scripts/export-report.sh <task>` and safe to commit. `.crew/tasks/<task>/report.md` remains the working copy; when `docs/reports/` exists, `check-closeout.sh` requires the export to match it. |
| `docs/` | you | Project facts, decisions and architecture belong here. |

Prefer the overlay to editing the crew folder, including to "fix" a role or skill
for your project: put the file in `crew-local/agents/roles/` or
`crew-local/agents/skills/` (same tier), name the role in `roster.conf` or toggle
the skill in `skills.conf`, and the overlay wins. If the crew itself is wrong,
see [`contributing.md`](./contributing.md).

`docs/template-history/` is crew-internal history; a host never needs it, and it
stays in place when the pin moves.

## What to read first

| Question | File |
| --- | --- |
| What is this project, and what may an agent touch? | `AGENTS.md` (host root) |
| Who is staffed, with which skills and limits? | `roster.conf` and `skills.conf` (host root) |
| What is our stack, and how do the pieces fit? | the host's `docs/architecture.md` |
| What commands run the checks? | the host's `docs/` and build files |
| How does my harness load the contract and pass the brief? | [`harness-interop.md`](./harness-interop.md) |
| What may agents never do, and how is that enforced? | `roleworks/docs/guardrails.md` |
| What does each role own and hand off? | `roleworks/agents/roles/` and [`meet-the-team.md`](./meet-the-team.md) |
| Which skill applies to this task? | `roleworks/agents/skills/` (the Captain names it in the brief) |
| What must the pipeline do? | [`ci-contract.md`](./ci-contract.md) and [`branch-protection.md`](./branch-protection.md) |
| How do we upgrade, and what may change? | this page and [`compatibility.md`](./compatibility.md) |
| Can we start with a smaller crew? | [`minimum-crew.md`](./minimum-crew.md) |
| Can a role delegate to workers? | [`delegation.md`](./delegation.md) |
| How do we report a crew bug? | [`contributing.md`](./contributing.md) |

## After the crew is in place

1. Keep project facts in your own `docs/`, never in the crew folder.
2. Add format/lint/typecheck/test commands to your tooling, then set
   `REQUIRE_TOOLING=1` in the pipeline so a green build cannot mean "nothing
   ran". A toolchain the crew does not discover (`just`, `task`, `pnpm`, `uv`,
   `deno`) becomes `scripts/verify.d/<name>.sh`; do not edit the wrapper.
3. Copy a CI adapter (`bash roleworks/scripts/hire.sh --with-ci github|gitlab`,
   or copy one from `roleworks/agents/templates/ci/` by hand) and turn on the
   required check in [`branch-protection.md`](./branch-protection.md).
4. Install the pinned scanner when you want the secret scans to run:
   `bash roleworks/scripts/install-scanners.sh` (run by you, never by
   `hire.sh`). A skipped scanner warns in this release and fails by default from
   the next minor unless `ALLOW_SKIPPED_SCANNERS=1` is set.
5. Optionally install hooks: `PROJECT_ROOT="$PWD" bash
   roleworks/scripts/install-hooks.sh` for the pre-commit `verify.sh` hook, and
   `PROJECT_ROOT="$PWD" bash roleworks/scripts/install-hooks.sh --commit-msg`
   for the hook that adds `Crew-Task: <task-id>` from the single open brief.
   The pre-commit hook is a local convenience and can be bypassed with
   `--no-verify`; the CI check is the real merge gate. Optional harness recipes
   (stop hook exit 2 feedback, deny rules for `.env`/resets/merges, sandbox and
   acceptance-test protections) are in [`harness-interop.md`](./harness-interop.md).
6. Set `product_paths=` in `roster.conf` (or pass `--product-paths` to
   `hire.sh`) to enable diff scope and the committed-history brief check
   (`history`), which starts in `require_task_trailer=warn` mode; `SCOPE_PATHS`
   overrides it per run, and with neither set host mode prints a `SCOPE WARNING`
   and does not guess a default. See [`guardrails.md`](./guardrails.md) §7.
7. Add top-level folders as they appear, and set `layout=` when you want every
   one of them enforced ([schema](./crew-config.md)).

A package in a subfolder is the gap this leaves, and the most common first task
falls into it. `verify.sh` discovers tooling at the host root only, so an app in
`my-app/` is never built or linted; a green run proves the crew's checks and
nothing about the app. `REQUIRE_TOOLING=1` does not catch it either — it requires
some root check to run, not yours. Give the package its own
`scripts/verify.d/my-app.sh` that runs its build, lint and tests, and confirm
breaking it makes the gate fail. Details:
[`wire-verify`](../agents/skills/roles/wire-verify.md) § A package in a subfolder.

## Upgrading

```bash
git -C roleworks fetch --tags
git -C roleworks checkout <tag>
./scripts/verify.sh
git add .gitmodules roleworks
git commit -m "chore: move the crew pin to <tag>"
```

[`CHANGELOG.md`](../CHANGELOG.md) says what the new version expects of host-owned
files. The checked-out tag is the version you are running; no file records it.
`git -C roleworks describe --tags` names it and `git -C roleworks status
--short` shows local edits — both are diagnostics, not a gate. What a minor
version may change: [`compatibility.md`](./compatibility.md).
