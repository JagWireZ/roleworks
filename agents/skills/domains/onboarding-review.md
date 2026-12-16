<!-- crew-skill
owner: scout
stacks: any
-->

# Review a new-user onboarding flow

Scope: assess time-to-first-success and friction in a new-user flow. Not in
scope: redesigning the product or fixing docs; report the friction with owners.
Owner role: Scout.

## Inputs

- The new-user persona and entry point: install, sign up, first project.
- The shipped docs and the release candidate.
- A clean environment with no team knowledge or cached credentials.

## Steps

1. Define the first success the docs promise, in observable terms.

2. Start clean and follow the docs as a first-time user. Count steps/commands
   and record elapsed time to first success.

3. At each step, note friction: a missing prerequisite, a command needing
   guessed arguments, an unexplained error, a dead end with no recovery, or an
   extra account/credential required.

4. Classify each friction item as docs, product, or both, and suggest the
   smallest fix. Do not count a step you skipped as friction-free.

5. Record the result and the friction table in `acceptance-report.md`, then
   check it:

   ```bash
   bash <crew_dir>/scripts/check-handoff.sh .crew/tasks/<task>/acceptance-report.md
   ```

## Done when

- Steps and time to first success are recorded from an actual clean run.
- Every friction item has an owner and a suggested fix; unperformed steps are
  named as not tested.
- The acceptance report exists and `check-handoff.sh` exits `0`.
