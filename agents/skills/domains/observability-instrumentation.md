<!-- crew-skill
owner: builder
stacks: any
-->

# Add observability instrumentation

Scope: add logs, metrics and traces that answer an operational question without
leaking secrets or personal data. Not in scope: installing an observability
vendor, or emitting every request field by default.
Owner role: Builder.

## Inputs

- The operational question the instrumentation must answer.
- The project's existing logger/metric/trace library and emission points.
- The secret and personal-data rules in `docs/guardrails.md` §3 and the
  project's data policy.

## Steps

1. State the question — "why does checkout fail?", "how slow is the export?" —
   and pick the smallest signal that answers it: a structured log, a counter or
   histogram, or a span.

2. Emit structured fields with stable keys, a correlation/request id, and a
   severity. Never log credentials, tokens, full request bodies, or personal
   data; redact or hash identifiers at the call site.

3. Add tests that assert the sensitive fields are absent or redacted, and that
   the event fires on the success and failure paths:

   ```bash
   ./scripts/verify.sh --only test; echo "exit=$?"
   ```

4. Note any dashboard or alert expectation in `build-report.md` and the docs
   the brief named.

5. Run the gate:

   ```bash
   ./scripts/verify.sh; echo "exit=$?"
   ```

## Done when

- Every new log/metric/trace names the question it answers.
- A test proves no secret or personal field is emitted, and passes.
- `./scripts/verify.sh` exits `0`.
