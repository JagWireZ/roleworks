<!-- crew-skill
owner: scout
stacks: any
-->

# Walk the published journey

Scope: follow the published docs literally and record every point where
guessing was required. Not in scope: reading the source to fill a docs gap, or
fixing the docs/product.
Owner role: Scout.

## Inputs

- The exact release candidate and clean environment.
- The shipped README/setup pages a first-time user receives.
- `.crew/tasks/<task>/acceptance-report.md`, from `agents/prompts/acceptance-report.md`.

## Steps

1. Start at the documentation's own entry point, not a shortcut or a path
   from the repository source. Note where you had to look to find it.

2. Follow every step as written. When the text implies a prerequisite it does
   not state or a command needs an argument the docs omit, record the exact
   point, the assumption you had to make, and whether the workaround came from
   docs or source knowledge.

3. Complete the main workflow and note whether the docs tell a new user how to
   recognize success and how to recover from a common mistake.

4. Retry the failing journey once from the same clean starting state before
   reporting it. Classify each issue as docs, product, or both with a suggested
   fix.

5. Write the steps table and findings into `acceptance-report.md` and check it:

   ```bash
   bash <crew_dir>/scripts/check-handoff.sh .crew/tasks/<task>/acceptance-report.md
   ```

## Done when

- Every attempted step has expected and actual results, including those that
  worked.
- Each point where guessing was required is recorded with docs/product/both and
  a suggested fix.
- The acceptance report's verdict matches Ready/Blocked/Incomplete and
  `check-handoff.sh` exits `0`.
