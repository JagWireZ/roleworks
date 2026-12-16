<!-- crew-skill
owner: dispatcher
stacks: any
-->

# Prepare a change-management record

Scope: prepare the approval record, risk classification and rollback owner for
a change. Not in scope: approving the change or claiming an approval nobody
gave.
Owner role: Dispatcher.

## Inputs

- The change, its release/commit, and the affected systems and users.
- `docs/guardrails.md` §2 for the five human gates.
- The change window, rollback plan (`rollback-plan`) and verification result.

## Steps

1. Classify the risk by blast radius (docs-only, code, config, data, release)
   and state the reversibility: how long the rollback takes and what state it
   restores.

2. List every approval the change requires from the human gates: deploy/publish,
   push to shared branch, package/crew release, spend, migration against real
   data. Leave each approval pending until a named human gives it.

3. Name the rollback owner (a role, not a guess) and the verification that
   proves the change worked after deploy.

4. Write the record:

   | Field | Value |
   | --- | --- |
   | Change / version | `<...>` |
   | Risk class | `<...>` |
   | Affected systems | `<...>` |
   | Required approvals | `<pending/name+time>` |
   | Rollback owner + command | `<role> — <command>` |
   | Post-change verification | `<command and expected result>` |

5. Check every approval field is either a named human approval or explicitly
   `pending`:

   ```bash
   grep -nE 'pending|approved' <record path>
   ```

## Done when

- Risk class, affected systems, required approvals, rollback owner/command and
  verification are all filled from real facts.
- No approval is marked given without a named human; pending stays pending.
- `./scripts/verify.sh` exits `0`.
