<!-- crew-skill
owner: sentinel
stacks: any
-->

# Assess a change against FedRAMP

Scope: assess a change against FedRAMP Moderate/High controls and the
authorization boundary. Not in scope: legal advice or claiming an authorization
without an assessor.
Owner role: Sentinel.

## Inputs

- The change and the system's FedRAMP impact level (Moderate or High).
- The authorization boundary: which components, regions and services are in
  scope, and which are inherited from the cloud provider.
- The control implementation and evidence docs the project keeps.

## Steps

1. State whether the change is inside the authorization boundary, adds a new
   component or service to it, or sits outside it.

2. Map the change to the NIST 800-53 control families it touches — access
   control (AC), audit (AU), configuration management (CM), identification and
   authentication (IA), incident response (IR), system integrity (SI),
   encryption (SC), supply chain (SR).

3. For each mapped control, record the implementation and the evidence the
   change creates or requires (config, log, test, document).

4. Mark each control `met`, `gap` or `inherited from provider`. Name any new
   service that is not covered by an existing authorization or provider
   inheritance.

5. Write the boundary impact and control table in the report, with severity and
   blocker per gap; escalate authorization-boundary changes to the human owner.

## Done when

- The change's position in the authorization boundary is stated in one line.
- Each touched control family has a status and evidence pointer or gap.
- Any boundary expansion or missing inheritance is flagged as a blocker for the
  human.
