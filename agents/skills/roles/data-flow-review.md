<!-- crew-skill
owner: inspector
stacks: any
-->

# Trace user data through a change

Scope: trace personal or sensitive data from input to storage to log and name
each gap. Not in scope: inventing a compliance policy; the finding is the
evidence of what the code does.
Owner role: Inspector.

## Inputs

- The diff and the endpoints, handlers, jobs or events it changes.
- The datastore schema and log/metric emission points.
- The project's recorded data policy in `docs/decisions/` or `docs/`, if any.

## Steps

1. List each data element the change handles and classify it: public,
   internal, personal, sensitive, secret.

2. Trace each element through four sinks: request input, transformation,
   storage (table/field/file), and log/output/error/third-party call.

3. For each sink, record the control present: minimization, redaction,
   encryption, access restriction, retention or deletion path.

4. Flag gaps as `blocking:` or `non-blocking:` with `file:line`: sensitive data
   in logs, unencrypted storage, unbounded retention, copied into fixtures.

5. Put the flow table and findings in `review.md`, with the explicit verdict.

## Done when

- Every sensitive data element has a source → storage → log/output row.
- Each row names the control or the gap, with `file:line` for the gap.
- `./scripts/verify.sh` exits `0` and the verdict is explicit.
