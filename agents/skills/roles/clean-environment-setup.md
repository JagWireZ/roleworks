<!-- crew-skill
owner: scout
stacks: any
-->

# Reproduce a clean-environment install

Scope: reproduce a clean-machine install with no team credentials or cached
state. Not in scope: fixing the installer; report where the docs or product
fail.
Owner role: Scout.

## Inputs

- The documented install path and the supported OS/runtime versions.
- A disposable environment: container, VM, or fresh user/home directory.
- No team credentials, no previous checkout, no global caches or config.

## Steps

1. Record the environment before installing: OS, runtime version, whether any
   project cache or credential is present:

   ```bash
   uname -a; <runtime> --version; env | grep -iE 'token|key|secret' || true
   ```

2. Follow the published setup instructions literally. Do not substitute a
   command you know works and do not pre-install a dependency the docs do not
   mention.

3. Record every step's expected and actual result, including where the docs
   assumed a tool or credential the clean machine does not have.

4. Complete the main first-run workflow and note the success signal the docs
   give.

5. Remove the disposable environment afterwards and write the results into
   `.crew/tasks/<task>/acceptance-report.md`; validate the report:

   ```bash
   bash <crew_dir>/scripts/check-handoff.sh .crew/tasks/<task>/acceptance-report.md
   ```

## Done when

- The install ran in a stated clean environment with no team credentials or
  cached state.
- Every step has expected/actual results, and gaps name the missing prerequisite
  or docs fix.
- The acceptance report exists and `check-handoff.sh` exits `0`.
