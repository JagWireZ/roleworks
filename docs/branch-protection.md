# Branch protection recipe

A workflow file runs checks; it does not block a merge. The gate is Enforced only
when the provider refuses to merge a pull request whose `verify` check failed.
This page lists the settings to turn on after copying a CI adapter from
`roleworks/agents/templates/ci/` (or running
`bash roleworks/scripts/hire.sh --with-ci github|gitlab`).

The contract a pipeline must meet is [`ci-contract.md`](./ci-contract.md). The
adapters call `scripts/install-scanners.sh`, so the pinned scanner is present in
CI even when it is absent locally.

## GitHub branch rules (`master`, or the host's default branch)

Tick every item, then save the rule set:

- [ ] **Require a pull request before merging** — no direct pushes to the default
      branch.
- [ ] **Require status checks to pass before merging** — add `verify` (the job
      name in `agents/templates/ci/verify.github.yml`).
- [ ] **Require branches to be up to date before merging** — the check must pass
      on the merge result, not an older base.
- [ ] **Block force pushes**.
- [ ] **Include administrators** — owners follow the same gate.
- [ ] **Do not allow bypassing the above settings** (leave bypass lists empty).

Check the result: open a pull request with a deliberately failing check (for
example add a failing `test` script, or uninstall a scanner on a host without
`REQUIRE_SCANNERS` override) and confirm the merge button is blocked. A rule
that has never blocked a merge is Documented, not Enforced.

## GitLab protected branches

On the protected default branch:

- [ ] **Allowed to merge:** Maintainers (or nobody directly).
- [ ] **Allowed to push and merge:** nobody (or Maintainers only for hotfix
      branches you name separately).
- [ ] **Allowed to force push:** off.
- [ ] **Require a merge request** and require the `verify` job to succeed before
      merging (Project Settings → Merge requests → *Pipelines must succeed*).
- [ ] Require approval from a code owner where CODEOWNERS is configured.

## Other providers

Azure DevOps (*Branch policies → Build validation*), AWS CodeBuild and Jenkins
behind a branch policy all take the same shape: the `verify` command
(`REQUIRE_TOOLING=1 REQUIRE_SCANNERS=1 bash ./scripts/verify.sh`) must be a
**required** check on the default branch, direct pushes denied and force pushes
blocked. Use `agents/templates/ci/verify.generic.sh` as the runner step.

## Why this is the gate

- `verify.sh` exits non-zero on any failed check; the workflow never parses
  prose.
- Skipped scanners fail in CI because the templates set `REQUIRE_SCANNERS=1`.
  Locally this warning release prints `SCANNER WARNING` for a skipped scanner
  and still exits `0`; the next minor makes strict mode the default unless
  `ALLOW_SKIPPED_SCANNERS=1` is set
  ([`decisions/0017`](./decisions/0017-scanner-strictness-transition.md)).
- A local pre-commit hook is opt-in and can be bypassed with `--no-verify`; only
  the branch policy is a real merge gate.
