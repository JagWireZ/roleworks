<!-- crew-skill
owner: sentinel
stacks: any
-->

# Review a change against GDPR

Scope: review personal-data processing for lawful basis, minimization and
deletion. Not in scope: legal advice or determining the controller/processor
relationship for the organization.
Owner role: Sentinel.

## Inputs

- The change and the personal data it processes, including identifiers, logs
  and derived data.
- The processing purpose and recorded lawful basis, if one exists.
- The retention schedule, deletion mechanisms and data subject request paths.

## Steps

1. Build a processing inventory for the change: data element, purpose, lawful
   basis, recipients/processors, retention, location/transfer.

2. Check minimization: is each field necessary for the stated purpose, and is
   the processing limited to what the purpose requires?

3. Check retention and erasure: is there a defined period, and does a deletion
   path remove the data from storage, backups, logs and derived indexes? Does a
   data subject request path cover the new store?

4. Check consent and transparency where consent is the basis: recorded consent,
   withdrawal path, and notice coverage for new uses.

5. Check transfers and processors: what leaves the system or region, under what
   agreement or safeguard.

6. Write findings with `file:line`, severity and blocker status; escalate
   missing lawful basis or policy to the human owner.

## Done when

- Every personal data element has purpose, lawful basis, retention and recipient
  recorded.
- Deletion/erasure gaps and missing policy are named, with blockers escalated.
- Minimization verdict is stated per data element.
