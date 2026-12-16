<!-- crew-skill
owner: sentinel
stacks: any
-->

# Assess a change against HIPAA

Scope: assess a change against HIPAA Security and Privacy Rule safeguards —
PHI handling, access controls, audit logging and BAA boundaries. Not in scope:
legal advice or signing a BAA.
Owner role: Sentinel.

## Inputs

- The change and any PHI/ePHI it creates, receives, stores, transmits or logs.
- The system's access controls, audit logging and encryption configuration.
- The list of third parties that touch PHI and their BAA status.

## Steps

1. Identify every PHI/ePHI element and where it flows: input, storage, log,
   export, third-party call, backup.

2. Assess the three safeguard groups the change touches:

   - **Technical:** unique user identity, access control, audit logs, integrity,
     transmission encryption at rest and in transit.
   - **Administrative:** minimum necessary, workforce access review, training
     and incident procedures affected by the change.
   - **Physical:** device/medium controls if the change affects where PHI lives.

3. Check the minimum-necessary rule: is the change collecting, exposing or
   keeping more PHI than the purpose needs?

4. Check BAA boundaries: does the change send PHI to a service with no recorded
   BAA or to a new region/processor?

5. Write the assessment in the report: PHI flow table, safeguard status
   (`met` / `gap` / `not applicable`), severity and blocker per gap. Escalate
   any gap that needs a policy or BAA decision to the human owner.

## Done when

- Every PHI flow in the change is listed with storage, access and logging
  controls.
- Each gap names the safeguard, `file:line` where code is involved, severity and
  blocker status.
- Missing policy or BAA questions are escalated to the human, not assumed.
