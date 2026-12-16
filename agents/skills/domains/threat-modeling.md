<!-- crew-skill
owner: inspector
stacks: any
-->

# Lightweight threat modeling

Scope: produce a STRIDE-style threat model for a new trust boundary. Not in
scope: a full security program, or approving residual risk (the human does
that).
Owner role: Inspector, with Sentinel when enabled.

## Inputs

- The change and its new or changed trust boundary: user → service, service →
  database, service → third party, tenant → tenant.
- The assets in scope: data, credentials, availability, integrity.
- The existing controls.

## Steps

1. Draw the boundary and data flow in one text diagram, naming each external
   actor, process and store the change touches.

2. For each element and flow, enumerate the six STRIDE categories: Spoofing,
   Tampering, Repudiation, Information disclosure, Denial of service, Elevation
   of privilege.

3. Rate each credible threat low, medium or high, and name the existing control
   or the gap.

4. Propose one concrete mitigation per medium/high gap and name its owner.

5. Record the table in `review.md` (or the docs path the brief names):

   | Element / flow | STRIDE | Threat | Rating | Control or gap | Mitigation |
   | --- | --- | --- | --- | --- | --- |

6. Name the residual risks a human must accept, and do not mark them accepted
   yourself.

## Done when

- All six STRIDE categories were considered for each element/flow, even when
  none applies (say why).
- Every medium/high threat names a control or a mitigation with an owner.
- Residual risk is listed for the human and the review verdict is explicit.
