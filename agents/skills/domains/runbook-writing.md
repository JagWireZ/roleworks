<!-- crew-skill
owner: scribe
stacks: any
-->

# Write an operational runbook

Scope: write a runbook with alerts, diagnosis, rollback and escalation. Not in
scope: incident-response policy or changing production during the writing.
Owner role: Scribe, with Sentinel when the runbook is security-related.

## Inputs

- The service, symptom or alert the runbook covers.
- The real alert thresholds, dashboard/log locations and health commands.
- The rollback/recovery commands and the escalation path (roles, not private
  phone numbers in the crew).

## Steps

1. Name the service and the symptom that triggers the runbook, with the alert or
   threshold that fires.

2. Write diagnosis steps with exact commands and the reading that means "this is
   the cause" versus "keep looking".

3. Write the mitigation and rollback commands exactly, with the state each
   restores and the confirmation step after it.

4. Name the escalation path by role and when to escalate, plus what evidence to
   collect before escalating. Never put a secret in the runbook.

5. Mark which commands are safe to run without approval and which need the human
   gate, then run the docs check:

   ```bash
   ./scripts/verify.sh --only docs; echo "exit=$?"
   ```

## Done when

- Alert, diagnosis, mitigation, rollback, confirmation and escalation are all
  present, with exact commands.
- Every command states its risk and whether it needs a human gate.
- `./scripts/verify.sh --only docs` exits `0`.
