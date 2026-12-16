<!-- crew-skill
owner: scribe
stacks: any
-->

# Document a reference interface

Scope: document an API, schema or CLI from its real interface, with every
example verified. Not in scope: tutorial prose or describing an interface that
does not exist.
Owner role: Scribe.

## Inputs

- The interface source of truth: route/schema file, exported types, CLI `--help`
  output, or the running command.
- Every option, argument, status code, field and error the interface exposes.
- The docs path the brief declares.

## Steps

1. Read the interface from the code or `--help`; list every input, output,
   default, required/optional flag and error.

2. Document exactly what the interface accepts and returns, including type,
   units and constraints. Mark defaults explicitly; omit nothing that a caller
   can observe.

3. Run every example command or request and paste the real output:

   ```bash
   <example command>; echo "exit=$?"
   ```

4. Note deprecated/experimental fields with their effective version, and link
   to the how-to or tutorial instead of restating it.

5. Check for drift between the interface and the doc, then run the gate:

   ```bash
   ./scripts/verify.sh --only docs; echo "exit=$?"
   ```

## Done when

- Every example ran and its exit status is quoted from that run.
- Every option, field and error in the interface appears in the reference.
- `./scripts/verify.sh --only docs` exits `0`.
