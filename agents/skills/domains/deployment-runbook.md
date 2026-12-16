<!-- crew-skill
owner: dispatcher
stacks: any
-->

# Document and dry-check a deployment

Scope: document and dry-check the deployment sequence before the human gate.
Not in scope: running the real deployment, or storing secret values in the
runbook.
Owner role: Dispatcher.

## Inputs

- The release artifact/version and target environment.
- The deploy mechanism (CI job, IaC plan, script, platform CLI) and its
  dry-run/plan mode.
- Required config and secret *names* (never values), health checks and the
  rollback plan.

## Steps

1. List the deployment sequence in order: pre-checks, artifact promotion,
   config/secret injection, migration step (if any), deploy, verification and
   rollback trigger.

2. Run the dry-check the tool provides — plan, diff, `--dry-run`, render — and
   quote its output and exit status:

   ```bash
   <plan/dry-run command>; echo "exit=$?"
   ```

3. Confirm the plan changes only the intended resources and that the artifact
   version matches the release candidate.

4. Write the runbook with exact commands, the health check that proves success,
   the rollback trigger and command, and who must approve before each outward
   action. Put secret names only, never values.

5. Check the runbook names pre-check, deploy, verify, rollback and approval, and
   run the docs check:

   ```bash
   ./scripts/verify.sh --only docs; echo "exit=$?"
   ```

## Done when

- The dry-check ran and its plan/output is quoted with an exit status.
- The runbook has exact deploy, verification and rollback commands, with the
  human approval gate named.
- No real deployment ran and `./scripts/verify.sh --only docs` exits `0`.
