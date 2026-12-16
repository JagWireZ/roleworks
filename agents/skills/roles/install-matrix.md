<!-- crew-skill
owner: scout
stacks: any
-->

# Test the supported install matrix

Scope: test setup across the supported OS/runtime versions and state plainly
what was not tested. Not in scope: installing every OS or claiming coverage from
CI configuration alone.
Owner role: Scout.

## Inputs

- The supported matrix from the docs, CI config or package metadata: OS
  versions and runtime versions.
- The install instructions for each platform.
- The environments actually available to run.

## Steps

1. Write the supported matrix as rows before testing: OS × runtime version,
   with `to test` in the result column.

2. Run the documented setup in each available combination from a clean
   environment. Capture the command and its exit status for each row.

3. For a combination you cannot run, mark it `not tested` with the reason (no
   host, no runtime installed, needs a paid service). Never infer a pass from a
   similar row.

4. Record anything platform-specific that the docs omit — shell differences,
   line endings, path separators, package manager availability.

5. Put the completed matrix in `acceptance-report.md` and check it:

   ```bash
   bash <crew_dir>/scripts/check-handoff.sh .crew/tasks/<task>/acceptance-report.md
   ```

## Done when

- Every supported combination is marked pass, fail with output, or not tested
  with a reason.
- Commands and exit statuses are quoted for every run.
- The acceptance report exists and `check-handoff.sh` exits `0`.
