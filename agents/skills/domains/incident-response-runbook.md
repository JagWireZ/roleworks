<!-- crew-skill
owner: sentinel
stacks: any
-->

# Write an incident-response runbook

Scope: write the first-hour runbook for a suspected exposure or breach. Not in
scope: executing containment, rotating credentials or notifying regulators
yourself.
Owner role: Sentinel.

## Inputs

- The suspected exposure scenario: secret leak, data breach, unauthorized
  access, compromised dependency, lost device.
- The system architecture, data stores, credential owners and on-call contacts.
- The legal/notification obligations recorded by the organization, if any.

## Steps

1. Define the trigger and the first responder's first action: stop the spread
   without destroying evidence.

2. Write the first-hour sequence with exact commands or console steps:

   - **Contain:** disable the credential, block the path, isolate the host.
   - **Preserve:** snapshot logs and state before cleanup; never copy secrets
     into tickets.
   - **Assess:** what data, which tenants, what time window, is it still
     accessible?
   - **Notify:** who decides, who must be told (internal owner, legal, DPO,
     affected users), and by when.
   - **Rotate:** which credentials are revoked and reissued, in what order.
   - **Recover and review:** restore, verify, monitor, and schedule the
     post-incident review.

3. Name a single incident commander role and backup; leave phone/address
   placeholders in the project's own runbook, not in the crew.

4. Include evidence-preservation commands that do not expose secrets, and a
   rollback/validation command after recovery.

5. Check the runbook has every phase and a named owner:

   ```bash
   grep -nE 'Contain|Preserve|Assess|Notify|Rotate|Recover' <runbook path>
   ```

## Done when

- Every phase names an action, an owner and the evidence it produces.
- No step asks the first responder to copy secrets into a ticket or delete
  evidence.
- The runbook is linked from the docs page that owns incident response.
