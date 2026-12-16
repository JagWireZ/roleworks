<!-- crew-skill
owner: inspector
stacks: any
-->

# Review a diff for security

Scope: review one diff for injection, authorization gaps, unsafe
deserialization, and secret exposure. Not in scope: general style review, or
fixing the code (report it).
Owner role: Inspector.

## Inputs

- The diff (`git diff <base>...<head>`) and the brief's declared paths.
- The secret scanner (`./scripts/verify.sh --only secrets`).
- The trust boundaries the change touches: input parsing, auth, serialization,
  outbound calls, logs.

## Steps

1. Read the diff cold and list every new input that reaches a sink: query,
   template, shell, filesystem path, URL fetch, deserializer, error message.

2. Check each sink for injection and unsafe parsing: parameterized queries,
   escaped output, allow-listed paths, no `eval`/unsafe deserialization on
   untrusted data.

3. Check authorization on every new or changed path: authentication required,
   role or tenant check present, default deny, no client-side-only check.

4. Check secret exposure: no credential-shaped strings in code, fixtures, logs
   or error messages; config reads from env or a secret store.

5. Run the scanner and quote it:

   ```bash
   ./scripts/verify.sh --only secrets; echo "exit=$?"
   ```

6. Write each finding as `blocking:` or `non-blocking:` with `file:line` and the
   reason, in `review.md`; state the verdict explicitly.

## Done when

- Every new sink and authorization path is checked and every finding names
  `file:line`.
- A planted injection, missing authz or committed secret gets a `blocking:`
  finding; the clean diff does not.
- The scanner result is quoted and the verdict is explicit.
