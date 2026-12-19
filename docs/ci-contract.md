# CI contract

**The crew ships no pipeline.** Pipelines are provider-specific — GitHub Actions,
GitLab CI, Azure DevOps, AWS CodeBuild, Jenkins, Buildkite, TeamCity — so any file
committed here would be wrong for most hosts.

What the crew owns is the *contract*: the command a pipeline runs and the exit
status it trusts. Providers are adapters, written in the host project.

## The contract

A pipeline is compliant when it:

1. Runs the **host wrapper** `bash ./scripts/verify.sh` from the host root, on a
   clean checkout. Never `roleworks/scripts/verify.sh`: the crew's copy resolves
   `PROJECT_ROOT` from its own location and would check the crew folder. Use
   `bash` explicitly — the executable bit does not survive every checkout.
2. Treats the **exit status as the gate**: `0` passes, anything else fails the
   build. Never parse prose.
3. Is **non-interactive**: no TTY, prompts, pagers or editors.
4. Writes a **human-readable summary** naming each check and its outcome.
5. Requires **no secrets**. A check that needs credentials reports `skipped`, and
   the log says so: skipped checks are printed under `NOT PROVEN:`.
6. Assumes a **Linux x86_64 agent** with `bash` and POSIX tools. Windows agents
   need Git Bash or WSL; document that in the host.

## Strict mode

`verify.sh` exits `0` when a repository has no tooling configured, so a fresh host
passes out of the box — in a pipeline, a green check that proves nothing.

`REQUIRE_TOOLING=1` changes that: a run with zero project checks prints why and
exits non-zero. It also requires at least one **test** check, because lint and
typecheck alone can be green in a project where nothing works.

```bash
REQUIRE_TOOLING=1 bash ./scripts/verify.sh
```

## Environment switches

The only switches the crew reads:

| Switch | Default | Effect |
| --- | --- | --- |
| `REQUIRE_TOOLING=1` | unset | A run with no project check, or no test check, fails |
| `REQUIRE_SCANNERS=1` | unset | A skipped `secrets`, `secrets-history` or `licenses` scanner fails |
| `SCOPE_PATHS="src/ tests/"` | unset | Runs the opt-in diff-scope check; unset means no path check |
| `HISTORY_BASE=<rev>` | unset | Base revision for `secrets-history` (`<rev>..HEAD`) and the `history` trailer check; defaults to the merge base with `origin/master` or `master` |
| `PR_TITLE`, `PR_BODY_FILE` | unset | Squash-merge fallback for the `history` check: the PR title/body may carry `Crew-Task:` when commits lost the trailer |

A green run that skipped checks prints them under `NOT PROVEN:` and exits `0`.
Scanner checks additionally report `passed`, `failed` or `skipped (tool missing)`
and are counted on a final `scanners:` line. This warning release prints a
`SCANNER WARNING` for skipped scanners and still exits `0`; the next minor makes
skipped scanners fail by default unless `ALLOW_SKIPPED_SCANNERS=1` is set
([`decisions/0017`](./decisions/0017-scanner-strictness-transition.md)).

## Extension point: `scripts/verify.d/`

Discovery covers npm scripts, `pyproject`/`setup.cfg`, `go.mod`, `Cargo.toml` and
a `check:` target in `Makefile`. A host on `just`, `task`, `pnpm`/`bun`, `uv` or
`deno` adds `scripts/verify.d/<name>.sh`; nothing in the wrapper is edited.

Each `*.sh` runs in name order (`LC_ALL=C`), after discovery and scanners and
before the crew's own checks, with `PROJECT_ROOT` exported and the working
directory at the host root. Each file is one check:

| Status | Meaning |
| --- | --- |
| `0` | The check passed |
| `3` | Skipped: a needed tool is absent. **Never return 0 for a missing tool** |
| anything else | Failed; the exit status is the gate |

`--list` includes the extension checks, and `--only verify.d/<name>` runs exactly
one. A name that matches nothing exits `2`.

## Adapters (host-owned templates — never run from the crew folder)

Ready-to-copy adapters live under `agents/templates/ci/`:

| Template | Copy to | Provider |
| --- | --- | --- |
| `verify.github.yml` | `.github/workflows/verify.yml` | GitHub Actions |
| `verify.gitlab-ci.yml` | `.gitlab-ci.yml` | GitLab CI |
| `verify.generic.sh` | your runner's CI config or repo | any shell runner (Azure DevOps, CodeBuild, Jenkins, cron) |

Each adapter checks out with full history and submodules, calls the crew's
`scripts/install-scanners.sh` (pinned gitleaks with a checksum check) and runs
the gate with `REQUIRE_TOOLING=1` and `REQUIRE_SCANNERS=1`. They are reference
material only: the crew repository ships no `.github/` or `.gitlab-ci.yml`, and
the templates are never executed from the crew folder
([`decisions/0016`](./decisions/0016-host-owned-ci-adapters.md)).

Copy one by hand, or let the installer do it once:

```bash
bash roleworks/scripts/hire.sh --with-ci github   # or: --with-ci gitlab
```

`--with-ci` writes only the one adapter file, never overwrites a different
existing file (it refuses before writing anything), keeps an identical file as
`keep` with exit `0`, and is listed by `--dry-run`. Without the flag `hire.sh`
writes nothing CI-related and prints the manual copy step.

## Enforcement lives in the branch policy

A workflow file does not block a merge. Each provider has its own name for the
same thing — required status check, branch protection, branch policy. Until that
gate is on, the guardrail is *Documented*, not *Enforced*. The exact settings
are a checklist in [`branch-protection.md`](./branch-protection.md):

> The `verify` job must be a **required** check on the default branch, and direct
> pushes to the default branch must be denied.

The default branch here is `master`, kept deliberately
([`decisions/0004`](./decisions/0004-hosting-and-default-branch.md)). A host on
two forges commits both adapters and sets the same policy on each; the contract
stays single, only the enforcement is duplicated.

## Decisions the host makes

Keep these out of the crew and record the choice in the host's
`docs/decisions/`: runtime version pinning, dependency caching, OS/arch matrix,
artifacts, coverage thresholds, test reporting, separate scanning jobs, timeouts
and cost controls.

## Rules for agents

- **Never add provider-specific CI config to the crew.**
- In a host, put the adapter where the provider expects it, keep it thin —
  checkout, then `bash ./scripts/verify.sh` — and document the branch policy.
- Never run a CI adapter from the crew folder: copy it into the host. Never
  re-implement tool discovery in YAML. Teach `verify.sh` and every provider gets
  it for free.
- If a provider cannot run bash, say so and stop; do not fork the checks.
