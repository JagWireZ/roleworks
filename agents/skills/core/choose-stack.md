<!-- crew-skill
owner: captain scribe
stacks: any
-->

# Choose the stack

Scope: record the host project's stack in one ADR, then reflect it in the host's
stack table. Not in scope: installing any of it (that is `wire-verify`), and
changing the crew's neutrality — the crew never gets a stack.
Owner role: Captain, with the Scribe.

Every path below is the **host's** (`PROJECT_ROOT`), not the crew folder's: the
stack belongs to the project, and the crew's own `docs/architecture.md` describes
the library.

## Inputs

- A host that has hired the crew.
- The host's `docs/architecture.md`. If it has none, create it first with the
  Overview, Stack, Components and Data flow headings; the table starts at `_TBD_`.
- The constraints you are choosing under: who deploys it, what the team already
  operates, and the license policy in the crew's `docs/decisions/0003`.
- The host's `docs/architecture.md` and `docs/decisions/`.

## Steps

1. Confirm nothing is chosen yet: `grep -c '_TBD_' docs/architecture.md` prints
   `4` or more (all commands run at the host root). Any other value means a stack
   is already recorded — read it and stop rather than choosing twice.

2. Take the next free number:

   ```bash
   ls docs/decisions | sort | tail -1
   ```

3. Write `docs/decisions/NNNN-stack.md` with exactly these three headings, in
   this order:

   - `## Context` — the constraints, including deployment target and team size.
     If you are not taking the default recorded in `docs/decisions/0005`
     (TypeScript/Node, Vitest, `license-checker`), this section names the
     constraint that rules it out. A deviation with no constraint here is a
     preference, not a decision.
   - `## Decision` — one line per concern: language and runtime version, package
     manager, test runner, lint/typecheck, and datastore or "none yet".
   - `## Consequences` — what gets easier, what gets harder, and the **reversal
     cost**: how much changes if this is wrong in a month. "Cheap to reverse" is
     only allowed when it is true.

4. Copy the same choices into the `### Stack` table in the host's
   `docs/architecture.md`, replace the `Status:` line with one sentence naming the
   stack, and point it at the record: `Recorded in \`decisions/NNNN-stack.md\`.`

5. Install nothing. No `package.json`, no lockfile, no tool download — recording
   is the deliverable, and `verify.sh` must still report that no project check
   ran. Installation is the next skill's job.

## Done when

- `grep -c '^## ' docs/decisions/NNNN-stack.md` prints `3`.
- `grep -c '_TBD_' docs/architecture.md` prints `0` in the host tree.
- `./scripts/verify.sh` exits `0`, still with no project check.
