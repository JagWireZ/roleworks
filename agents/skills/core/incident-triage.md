<!-- crew-skill
owner: any
stacks: any
-->

# Triage an incident

Scope: stop, preserve state, and escalate a production or security incident to
the human owner. Not in scope: fixing production data, rotating credentials, or
running destructive commands without instruction.
Owner role: any.

## Inputs

- What was observed, when, and by which command, alert or report.
- The affected system or path, and the current tree state.
- The human owner to notify.

## Steps

1. Stop the action that is making it worse. Do not run `rm`, resets, restarts or
   migrations to "clean up" — preserving state comes first.

2. Preserve evidence without copying secrets: record the command output, log
   location, timestamp, and affected identifiers in
   `.crew/tasks/<task>/incident.md`.

3. Classify the blast radius as production, security, data or local, and state
   whether real data or credentials may be exposed.

4. Escalate to the human owner with one message: what happened, what is
   affected, what was stopped, and the one decision they need to make.

5. Write the summary in this shape:

   ```markdown
   # Incident: <short title>
   - Observed: <what, when, command>
   - Impact: <blast radius and data/secret risk>
   - Preserved: <paths and logs>
   - Stopped: <actions halted>
   - Decision needed: <one question for the human>
   ```

6. Confirm nothing destructive ran and the tree still reflects the preserved
   state:

   ```bash
   test -s .crew/tasks/<task>/incident.md
   git status --porcelain
   ```

## Done when

- The human has been told what happened, what is affected and what decision they
  own.
- `incident.md` exists with all five fields filled from observed facts.
- No destructive command, credential rotation, deploy or spend was run.
