<!-- crew-skill
owner: captain
stacks: any
-->

# Classify request risk

Scope: classify a request by blast radius — docs-only, code, config, data or
release — and pick the staffed roles and gates it needs. Not in scope: approving
a risky action; the human gates stay with the human.
Owner role: Captain.

## Inputs

- The request and the files it will touch.
- `roster.conf` (`roles=`) and `skills.conf` (enabled skills).
- `docs/guardrails.md` §2 for the five human gates.

## Steps

1. Classify the highest blast radius the change reaches, from lowest to highest:
   **docs-only**, **code**, **config**, **data**, **release**. When a change
   touches more than one, record the highest and name the others.

2. List which enabled roles the class requires:

   - code → Builder, Gauntlet, Inspector;
   - dependency, secret, permission or config → Sentinel when enabled;
   - docs that the change makes untrue → Scribe when enabled;
   - data or release → the relevant human gate and Dispatcher when enabled.

3. Name any human gate the change crosses: deploy/publish, push to shared
   branch, package/crew release, spend, migration against real data.

4. Record one line in the brief's **State**:

   ```markdown
   - Risk class: <docs-only|code|config|data|release> — roles: <...>; human gate: <...>
   ```

5. Verify the roles named are actually enabled in `roster.conf`:

   ```bash
   ./scripts/verify.sh --only crew; echo "exit=$?"
   ```

## Done when

- The brief names the highest risk class, the roles it requires, and any human
  gate.
- Every named role is in `roles=`; an unstaffed need is reported as blocked, not
  assumed.
- `./scripts/verify.sh --only crew` exits `0`.
