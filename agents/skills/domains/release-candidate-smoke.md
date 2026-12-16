<!-- crew-skill
owner: scout
stacks: any
-->

# Smoke-test a release candidate

Scope: run a minimal smoke checklist against an exact release candidate and
report the result. Not in scope: full regression testing or fixing the
candidate.
Owner role: Scout.

## Inputs

- The exact release candidate: tag, commit sha or artifact checksum.
- The critical happy paths from the user docs.
- A clean or pre-release environment and the candidate artifact.

## Steps

1. Record the candidate identity before touching it — tag/sha/digest — and
   confirm the artifact matches:

   ```bash
   git rev-parse HEAD
   git status --porcelain
   ```

2. Choose the smallest set of smoke checks that would fail if the release were
   broken: install/start, one core workflow, the documented success signal.

3. Run each check from the clean environment, capturing the exact command and
   output. Do not substitute a development build for the candidate.

4. Verify the artifact's version matches the release notes/changelog entry and
   that rollback instructions exist.

5. Write the smoke result (PASS/FAIL per item, commands, outputs, any item not
   run) into `acceptance-report.md` and check it:

   ```bash
   bash <crew_dir>/scripts/check-handoff.sh .crew/tasks/<task>/acceptance-report.md
   ```

## Done when

- The exact candidate identity is recorded and matches the tested artifact.
- Every smoke item has a command, output and PASS/FAIL; unrun items are named.
- The report exists and `check-handoff.sh` exits `0`.
