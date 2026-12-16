# Architecture

Roleworks is a library, not a product: roles, a written contract, guardrails
and the scripts that enforce them. A host hires it as a pinned `roleworks/`
folder and upgrades by moving the pin
([0009](./decisions/0009-hiring-as-a-pinned-crew.md)). Nothing here describes a
host's stack; each host owns its own `docs/architecture.md`.

## Three layers

| Layer | Files | Job |
| --- | --- | --- |
| Contract | `CREW.md`, `agents/templates/AGENTS.host.md`, `agents/roles/` | Say who may do what, and when work is done |
| Guardrails | `docs/guardrails.md`, `scripts/verify.sh`, `scripts/verify.d/`, `.gitignore` | Stop the wrong thing from landing |
| Knowledge | `docs/`, `agents/skills/`, `agents/prompts/` | Preserve context across agents and sessions |

## Design rules

- **One source of truth per rule.** The boundary lives in `CREW.md` (mirrored by
  the host scaffold); its enforcement lives in `docs/guardrails.md`. Elsewhere
  it is a link.
- **Enforcement is a command or it is a label.** Never call something "enforced"
  without a check that fails.
- **Every path is documented.** A directory an agent cannot find is one it will
  reinvent.
- **Skills are opt-in.** The agent loads the skill named for the task and reports
  which one it used.
- **No product or platform opinions.** No framework, datastore, CI provider or
  hosting config. Integrations are adapters described by a contract
  ([`ci-contract.md`](./ci-contract.md)) and written in the host.
- **Host-owned files are written once** by `scripts/hire.sh`; it has no upgrade
  duty.

## How a host carries the crew

```
my-project/
├── AGENTS.md            # the contract agents load here
├── roster.conf          # the roster: roles, stack notes, limits
├── skills.conf          # skill toggles: <name>=on|off
├── scripts/
│   └── verify.sh        # thin wrapper: set PROJECT_ROOT, exec the crew's verify
├── crew-local/          # optional overlay: project-specific roles and skills
├── docs/reports/        # optional durable export of closeout reports
└── roleworks/           # the pinned crew (vendor content)
```

- `roleworks/` is read-only for the host: an edit to a tracked file is replaced
  on the next pin move, so project-specific roles and skills go in `crew-local/`.
- `scripts/verify.sh` resolves the host root, exports `PROJECT_ROOT` and
  `CREW_MODE`, and execs the crew's `verify.sh`. Pipelines and agents run the
  wrapper, never the crew's copy.
- `scripts/verify.d/*.sh` is the host's extension point: name-ordered checks with
  the same exit contract as the crew's.
- `.crew/tasks/<task>/` at the host root holds task scratch: git-ignored by the
  block `hire.sh` writes, lost on a clone, and outside the vendor folder. It
  holds briefs, reports, the Captain closeout `report.md`, `handoffs/` and the
  assembly log; `docs/reports/<task>.md` is the optional host-owned durable
  export. Durable decisions go in the host's `docs/decisions/`.
- `verify.sh` in host mode also runs the `closeout` check: an open task with
  activity beyond the brief needs the Captain closing row and `report.md`, no
  pending handoff, and a matching export when `docs/reports/` exists. With no
  `.crew/tasks` scratch it reports skipped, never passed.
- Inspector, Sentinel and Scout run in fresh sessions; when the harness cannot
  start one, the current session writes a forwardable pending handoff that blocks
  closeout until cleared ([0015](./decisions/0015-role-sessions-and-handoff-fallback.md)).
- Ownership of every path is the table in [`hiring.md`](./hiring.md#what-you-own).

## Invariants

- `./scripts/verify.sh` exits 0 on a fresh crew clone with no setup.
- The Inspector is never the author of the change under review; Sentinel and Scout are fresh-session roles too.
- A task is not complete until `report.md` and the Captain closing row exist and agree with `review.md` ([0014](./decisions/0014-required-closeout-report.md)).
- No rule is listed with a level stronger than its enforcement.
- Relative links, the ADR index and the role and skill catalogs are checked by
  `scripts/check-docs.sh`.
- The checks have regression tests: `scripts/selftest.sh` proves each enforcement
  claim by making it fail first.
- A pipeline needs only checkout + `bash ./scripts/verify.sh`.
