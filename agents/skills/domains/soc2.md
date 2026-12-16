<!-- crew-skill
owner: sentinel
stacks: any
-->

# Map a change to SOC 2 evidence

Scope: map a change to SOC 2 Trust Services Criteria evidence needs. Not in
scope: issuing an opinion or writing the organization's control narratives.
Owner role: Sentinel.

## Inputs

- The change and the Trust Services Categories it touches: Security (required),
  Availability, Processing Integrity, Confidentiality, Privacy.
- The project's existing controls and evidence: change management, access
  review, monitoring, backups, incident process.

## Steps

1. Identify the categories and TSC criteria the change affects, and the control
   activity that addresses each (e.g. change approval, logical access, logging
   and monitoring, encryption, availability).

2. For each control, state what evidence proves it operated for this change —
   review record, test output, alert config, access log — and where that
   evidence lives.

3. Check the change against the common failure points: production access
   without approval, secrets shared outside a vault, monitoring gaps for the new
   path, missing rollback, unlogged privileged action.

4. Write the mapping table in the report:

   | TSC category | Criterion | Control activity | Evidence produced | Status |
   | --- | --- | --- | --- | --- |

5. Mark missing evidence as a gap with an owner; do not invent evidence.

## Done when

- Every affected TSC category has a mapped control and an evidence pointer or
  named gap.
- Gaps carry an owner and blocker status.
- No evidence is claimed unless it exists in the repository or was produced by a
  quoted command.
