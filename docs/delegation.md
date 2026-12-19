# Delegation (opt-in workers)

A role can hand parts of its own work to worker sub-agents when a task is large
enough to benefit, without adding roles to the pipeline and without weakening
the rule that the author never reviews their own change. Delegation is **off by
default**; with it off, tasks behave exactly as before.

## Who may delegate

| Role | Workers do | Extra rules |
| --- | --- | --- |
| Builder | Implement separate parts of a brief in parallel, such as a change, its tests and the docs | Acts as coordinator only for the task; may not review; rejects worker output with no check output |
| Scout | Research separate questions in parallel | Read-only; findings merged into one scout report |
| Gauntlet | Run different kinds of testing in parallel, such as unit, integration and regression | May not edit product code or the tests under judgment |
| Inspector | Act as independent reviewers, for example two on high-risk paths from `review_by_risk=on` | Each reviewer has a fresh session; the Inspector merges findings into one verdict and applies the five-nit cap |
| Sentinel | Run separate security checks in parallel, such as secrets, dependencies, permissions and exposure | Read-only; workers do not approve the change |

**Captain and Dispatcher may not delegate.** Workers are not roles, never count
toward the Inspector floor, and never write handoffs: the owning role keeps the
artifact and the verdict and records its workers in its own report.

## Shared rules

1. **Owner keeps the artifact and the verdict.** Workers do not write handoffs.
2. **One level only.** A worker cannot delegate further.
3. **Declared scopes.** Each worker has a named scope (file paths for writers,
   questions or check types for readers); Builder writer scopes must not overlap.
4. **Evidence required.** Each worker returns its check output; a row with no
   evidence fails `check-delegation.sh`.
5. **Shared limits.** The three-attempt and 40-turn caps apply to the owner's
   whole task. At most `max_workers` (default and ceiling 3) run at once per role
   and three crew-wide. The spend limit applies to the whole task.
6. **No reuse across roles.** A worker that helped build a change cannot act as a
   reviewer of it; Inspector and reviewer sessions are fresh.
7. **Read-only roles stay read-only.** Scout, Inspector and Sentinel workers get
   no write access to product code.

## Config (`roster.conf`)

```ini
# Off by default; only these five roles accept delegate.<role>.
delegate.builder=on
# delegate.scout=off
# delegate.gauntlet=off
# delegate.inspector=off
# delegate.sentinel=off

# Default and ceiling 3; a project may lower it, never raise it.
max_workers=3
```

`delegate.captain` or `delegate.dispatcher` fails the `crew` check. The minimal
crew (`roles=captain builder inspector`) has delegation off unless explicitly
enabled.

## Workers table in reports

Every role report template carries a `## Workers` section:

```markdown
## Workers

| Worker | Scope | Status | Evidence |
| --- | --- | --- | --- |
| w1 | src/auth/login.ts | Passed | `npm test -- auth` — exit=0 |
```

With no workers, write `Workers: none` or omit the table.

`scripts/check-delegation.sh` runs from `verify.sh` as the host `delegation`
check. It fails when:

- worker count exceeds `max_workers` for a role or crew-wide;
- a Builder writer scope overlaps another worker's scope;
- a worker row has no evidence (blank, `-`, `none`, `pending`);
- a report has worker rows while `delegate.<role>=off`, or for a role that may
  not delegate.

With no `.crew/tasks` scratch the check exits `3` (skipped, `NOT PROVEN:`), like
closeout.

## Documented only

Who actually ran a worker and whether its session was fresh cannot be checked by
a command. These stay **Documented** in
[`guardrails.md`](./guardrails.md), not Enforced. Worker identities and session
freshness are recorded declarations.

## Human gates and cost

Delegation never changes the five human gates (deploy, push to release, spend,
real-data migration) and never removes or replaces the Inspector. Cost multiplies
with worker count: the host's spend limit applies to the task as a whole, and
the ceiling of three plus the shared turn cap are the guardrail.
