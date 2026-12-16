<!-- crew-skill
owner: sentinel
stacks: any
-->

# Review cardholder data flows

Scope: review cardholder-data flows against PCI DSS scope reduction and
segmentation. Not in scope: legal advice or changing the merchant's SAQ level.
Owner role: Sentinel.

## Inputs

- The change and any cardholder data (CHD) or sensitive authentication data
  (SAD) it handles: PAN, expiry, name, CVV, track data, PIN.
- The network/data architecture: stores, services, hosts and segments.
- Whether a payment processor tokenizes card data or the system stores it.

## Steps

1. Identify whether the change touches CHD/SAD at all. If it does not, say so
   and stop with a no-scope note.

2. Trace the CHD flow: collection, transmission, storage, processing, logging,
   error reporting and deletion. Never log PAN, CVV or full track data.

3. Check scope reduction: can a processor token replace stored PAN, can the
   system avoid touching CHD, and is the change kept off the card-data
   environment path?

4. Check safeguards in scope: encryption in transit and at rest, key
   management, access restriction by role and need-to-know, audit logs, unique
   ids, and segmentation between the card-data environment and the rest.

5. Reference the relevant PCI DSS requirement numbers in each finding and write
   scope impact, gaps and blockers in the report.

## Done when

- The CHD/SAD flow (or absence) is stated with every sink it reaches.
- Each gap cites a PCI DSS requirement, a `file:line` where code applies, and a
  blocker status.
- Scope-reduction options that are possible are named as recommendations.
