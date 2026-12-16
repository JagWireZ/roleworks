<!-- crew-skill
owner: sentinel
stacks: any
-->

# Review against CIS Critical Security Controls

Scope: review a change against the applicable CIS Critical Security Controls
and safeguards. Not in scope: a full benchmark audit of every host or service.
Owner role: Sentinel.

## Inputs

- The change and the asset class it touches: endpoint, server, cloud, network,
  application, data.
- The CIS Implementation Group the organization targets (IG1, IG2 or IG3), if
  recorded.
- The existing configuration, logging, access and backup evidence.

## Steps

1. Identify the CIS control safeguards the change affects — inventory, data
   protection, logging/audit, access control, configuration management, backup,
   secure development, incident response.

2. For each safeguard, check the current implementation for the change and the
   evidence it leaves: config, scan output, log, test.

3. Compare against the safeguard's intent at the target Implementation Group;
   mark `met`, `partial` or `gap`.

4. Prioritize gaps by exploitability and blast radius, and propose the concrete
   fix per gap.

5. Write the table in the report with safeguard number, status, evidence,
   recommendation and blocker status; escalate gaps needing infrastructure or
   policy changes to the human.

## Done when

- Every affected safeguard has a status and an evidence pointer or gap.
- Priority and concrete recommendation are given per gap.
- Infrastructure or policy changes are escalated, not performed.
