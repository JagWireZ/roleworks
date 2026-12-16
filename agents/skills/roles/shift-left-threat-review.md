<!-- crew-skill
owner: sentinel
stacks: any
-->

# Shift a finding left into a check

Scope: turn a security finding into a check the gate can enforce. Not in scope:
patching the finding away without a check, or adding a check that cannot fail.
Owner role: Sentinel.

## Inputs

- The security finding: what went wrong, the file or pattern, and its severity.
- The gate's extension points: `verify.sh`, `scripts/verify.d/*.sh`,
  `scripts/check-licenses.sh`, the secret scan, and the project's tests.
- The guardrail registry in `docs/guardrails.md`.

## Steps

1. Restate the finding as a checkable invariant — "no unauthenticated route
   exposes `/admin`", "lockfile committed and in sync", "no secret literal in
   fixtures".

2. Pick the smallest existing gate that can enforce it: a unit/integration test
   for behavior, `scripts/verify.d/<name>.sh` for a project check, or a scanner
   config for a pattern.

3. Implement the check with the gate's exit contract: `0` pass, `3` skipped when
   a required tool is genuinely absent, anything else fail. A check that always
   exits `0` is not enforcement.

4. Plant the defect and prove the check fails; remove the defect and prove it
   passes:

   ```bash
   ./scripts/verify.sh --only <check>; echo "exit=$?"
   ```

5. If the registry level changes, update `docs/guardrails.md` in the same
   change, and add a case to `scripts/selftest.sh` when the check is part of the
   crew.

## Done when

- The finding maps to a named check, and the check failed on the planted defect
  and passed on the clean tree — both quoted.
- The gate exits `0` on the final state, and `--list` shows the new check if it
  is a `verify.d` script.
- Any guardrail level changed in the same commit, with no stale level left.
