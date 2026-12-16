# skills/

Procedures agents load **on demand**, not by default. A skill is worth writing
when an agent has had to figure out the same thing twice.

## Tiers

Skills are organized by how specific they are, so the Captain loads the
smallest set that fits the task:

| Tier | Folder | What belongs there |
| --- | --- | --- |
| Core | `core/` | Role-agnostic workflow every project needs (`handoff`, `choose-stack`). |
| Role | `roles/` | One role's craft procedure (`add-feature`, `review-diff`, `audit-dependencies`). |
| Domain | `domains/` | Compliance, regulation or specialty expertise composed with a role (HIPAA, FedRAMP, a docs style guide). See [`domains/README.md`](./domains/README.md). |

`stacks/` is a parallel layer of stack notes, not skills. A skill name resolves
in the overlay first (`crew-local/agents/skills/<tier>/<name>.md` or the legacy
flat `crew-local/agents/skills/<name>.md`), then the crew folder, in tier order
`core`, `roles`, `domains`, then flat for older hosts.

## Rules

- One skill = one outcome = one file.
- Name it after the outcome: `add-migration.md`, not `db-notes.md`.
- State scope and non-goals in the first two lines.
- Give exact commands, not descriptions of commands.
- The last step must be a check that proves the skill worked.
- Link the `docs/` page it depends on instead of restating it.
- Record which role normally owns it.

Community skills installed with `npx skills add <owner/repo> --skill <name>` land
in `.agents/skills/`; pin them there rather than hand-editing.

## Machine-readable header

Every skill file opens with a block the validator reads, so
`scripts/check-crew.sh` never has to guess from prose:

```markdown
<!-- crew-skill
owner: builder gauntlet
stacks: any
-->
```

- `owner:` one or more role names from `agents/roles/`, space-separated, or
  `any`. A role may only be configured with a skill that names it or says `any`.
- `stacks:` stack notes that apply, from `agents/skills/stacks/`, or `any`.

A skill listed in `skills.conf` with no block, or an empty or malformed `owner:`
or `stacks:` line, fails the `crew` check. The format and the keys are in
[`../../docs/crew-config.md`](../../docs/crew-config.md).

## Catalog

| Skill | Tier | Owner role | Trigger | Node | Python |
| --- | --- | --- | --- | --- | --- |
| `choose-stack` | core | Captain + Scribe | Before the first line of code | Active | Draft |
| `wire-verify` | roles | Builder | New tooling added; `verify.sh` must learn it | Active | Draft |
| `add-feature` | roles | Builder | Scoped feature request | Active | Draft |
| `fix-bug` | roles | Builder + Gauntlet | Reproducible defect | Active | Draft |
| `add-test` | roles | Gauntlet | Behavior exists without coverage | Active | Draft |
| `review-diff` | roles | Inspector | Before any merge | Active | Draft |
| `audit-dependencies` | roles | Sentinel | New dependency proposed | Active | Draft |
| `record-decision` | roles | Scribe | Expensive-to-reverse choice | Active | Draft |
| `prepare-release` | roles | Dispatcher | Verified change ready to ship | Active | Draft |
| `handoff` | core | Any | Task moves between roles | Active | Draft |
| `brief-writing` | core | Captain | Request needs a brief another agent can execute | Draft | Draft |
| `scope-control` | core | Captain | Scope creep must be cut before the build | Draft | Draft |
| `skill-authoring` | core | Any | A repeatable procedure becomes a skill | Draft | Draft |
| `overlay-authoring` | core | Any | A project needs its own role or skill | Draft | Draft |
| `incident-triage` | core | Any | Production or security incident reported | Draft | Draft |
| `decision-escalation` | core | Any | A blocking decision needs the human | Draft | Draft |
| `refactor-scoped` | roles | Builder | Structure-only change inside a path set | Draft | Draft |
| `add-migration` | roles | Builder | Schema or data migration needed | Draft | Draft |
| `feature-flag` | roles | Builder | Change must ship behind a flag | Draft | Draft |
| `api-contract-change` | roles | Builder | API contract changes | Draft | Draft |
| `edge-case-matrix` | roles | Gauntlet | Acceptance criteria need boundary cases | Draft | Draft |
| `regression-repro` | roles | Gauntlet | Defect reported before the fix | Draft | Draft |
| `test-data-synthetic` | roles | Gauntlet | Fixtures needed for tests | Draft | Draft |
| `flaky-test-triage` | roles | Gauntlet | Test fails nondeterministically | Draft | Draft |
| `security-review-diff` | roles | Inspector | Diff touches input, auth or secrets | Draft | Draft |
| `data-flow-review` | roles | Inspector | Change handles user data | Draft | Draft |
| `backward-compatibility-review` | roles | Inspector | Public interface or stored data changes | Draft | Draft |
| `concurrency-review` | roles | Inspector | Shared state, async or locks touched | Draft | Draft |
| `shift-left-threat-review` | roles | Sentinel | A security finding needs a gate check | Draft | Draft |
| `docs-verification` | roles | Scribe | Docs changed; commands and links need checking | Draft | Draft |
| `doc-information-architecture` | roles | Scribe | Content needs a home in the docs tree | Draft | Draft |
| `clean-environment-setup` | roles | Scout | Install must be reproduced clean | Draft | Draft |
| `journey-walkthrough` | roles | Scout | Release candidate ready for a docs walkthrough | Draft | Draft |
| `install-matrix` | roles | Scout | Setup must hold across the OS/runtime matrix | Draft | Draft |
| `rollback-plan` | roles | Dispatcher | Release needs a rollback path | Draft | Draft |
| `release-notes` | roles | Dispatcher | Verified change ready to document | Draft | Draft |
| `version-bump` | roles | Dispatcher | Release version must move | Draft | Draft |
| `task-slicing` | domains | Captain | Large request needs verifiable slices | Draft | Draft |
| `risk-triage` | domains | Captain | Request needs blast-radius classification | Draft | Draft |
| `stakeholder-questions` | domains | Captain | Request is ambiguous | Draft | Draft |
| `performance-profiling` | domains | Builder | Performance change proposed | Draft | Draft |
| `accessibility-implementation` | domains | Builder | UI change touches WCAG 2.2 AA | Draft | Draft |
| `observability-instrumentation` | domains | Builder | Logs, metrics or traces added | Draft | Draft |
| `contract-testing` | domains | Gauntlet | Provider/consumer contract changes | Draft | Draft |
| `load-testing` | domains | Gauntlet | Load behavior needs a bounded test | Draft | Draft |
| `security-abuse-cases` | domains | Gauntlet | Trust boundary changes | Draft | Draft |
| `threat-modeling` | domains | Inspector | New trust boundary added | Draft | Draft |
| `privacy-review` | domains | Inspector | Change touches personal data | Draft | Draft |
| `license-compatibility-review` | domains | Inspector | New or transitive dependency | Draft | Draft |
| `hipaa` | domains | Sentinel | PHI handling changes | Draft | Draft |
| `fedramp` | domains | Sentinel | Authorization boundary or controls change | Draft | Draft |
| `soc2` | domains | Sentinel | Trust Services evidence needed | Draft | Draft |
| `pci-dss` | domains | Sentinel | Cardholder data flow changes | Draft | Draft |
| `gdpr` | domains | Sentinel | Personal-data processing changes | Draft | Draft |
| `iso-27001` | domains | Sentinel | ISMS control evidence needed | Draft | Draft |
| `cis-controls` | domains | Sentinel | CIS safeguard review needed | Draft | Draft |
| `secrets-management` | domains | Sentinel | Credential storage or rotation changes | Draft | Draft |
| `supply-chain-security` | domains | Sentinel | Dependency provenance or build integrity changes | Draft | Draft |
| `incident-response-runbook` | domains | Sentinel | Suspected exposure needs a first-hour runbook | Draft | Draft |
| `access-control-review` | domains | Sentinel | Authn/authz or tenant isolation changes | Draft | Draft |
| `cryptography-review` | domains | Sentinel | Crypto, keys or TLS changes | Draft | Draft |
| `docs-style-guides` | domains | Scribe | House docs style needed | Draft | Draft |
| `reference-docs` | domains | Scribe | API or CLI reference needed | Draft | Draft |
| `tutorial-writing` | domains | Scribe | Task-oriented tutorial needed | Draft | Draft |
| `how-to-guides` | domains | Scribe | Goal-oriented how-to needed | Draft | Draft |
| `concept-explanation` | domains | Scribe | Architecture or decision explained | Draft | Draft |
| `runbook-writing` | domains | Scribe | Operational runbook needed | Draft | Draft |
| `adr-writing` | domains | Scribe | ADR needs tightening | Draft | Draft |
| `changelog-writing` | domains | Scribe | Host-facing release notes needed | Draft | Draft |
| `accessibility-docs` | domains | Scribe | Published docs need accessibility | Draft | Draft |
| `mobile-accessibility-testing` | domains | Scout | Mobile first-use accessibility pass | Draft | Draft |
| `onboarding-review` | domains | Scout | New-user onboarding flow review | Draft | Draft |
| `release-candidate-smoke` | domains | Scout | Release candidate smoke checklist | Draft | Draft |
| `change-management` | domains | Dispatcher | Approval record and risk class needed | Draft | Draft |
| `post-release-verification` | domains | Dispatcher | Release artifact reachability check | Draft | Draft |
| `deployment-runbook` | domains | Dispatcher | Deployment sequence needs a dry-check | Draft | Draft |

Statuses are **per stack**, `Planned` → `Draft` → `Active`: a skill is `Active`
only where it has been run successfully at least once. Node is proven by the
first project's dry run ([`decisions/0005`](../../docs/decisions/0005-first-project-stack.md));
Python is untested, so every skill is `Draft` there even though its file is the
same. Commands: [`stacks/python.md`](./stacks/python.md). The 66 skills added
after the first dry run are `Draft` on both stacks until a project runs them.

Default enablement is written by `scripts/hire.sh` into the host's
`skills.conf`: all core workflow, role craft and generic domain skills are
`on`; the compliance regimes (`hipaa`, `fedramp`, `soc2`, `pci-dss`, `gdpr`,
`iso-27001`, `cis-controls`) are `off` until a project opts in. The template is
[`../templates/skills.host.conf`](../templates/skills.host.conf).

## Sequence for a host's first change

Hire the crew first (`roleworks/scripts/hire.sh`, see `docs/hiring.md`), then
walk the thin loop in this order:

1. `choose-stack`
2. `wire-verify`
3. `add-feature`
4. `review-diff`

`fix-bug`, `add-test`, `audit-dependencies`, `record-decision`,
`prepare-release` and `handoff` cover the rest of the loop;
`docs/template-history/build-skills-library.md` is the crew-internal work order
that authored and ran them.

Do not hand-edit a skill in the crew folder: a local edit is lost on the next pin
move. To enable or disable a skill, change its line in `skills.conf` at the host
root (`<name>=on|off`; a missing line is `off`). To replace a skill's contents,
put a file of the same name at the same tier in
`crew-local/agents/skills/<tier>/` (or flat at `crew-local/agents/skills/`) and
enable it in `skills.conf`. The overlay wins.

## Stack notes

Skills call `./scripts/verify.sh --only <check>`; the command that check runs is
stack-specific and lives in `agents/skills/stacks/<stack>.md`. `--only test` is
the portable alias: it selects whichever test runner `verify.sh` discovered.

| Note | Stack | Status |
| --- | --- | --- |
| [`stacks/node.md`](./stacks/node.md) | TypeScript on Node with Vitest | Active |
| [`stacks/python.md`](./stacks/python.md) | Python: ruff, mypy, pytest, pip-licenses | Draft |

A note is `Draft` until a project on that stack has run its commands end to end.
`stacks/` is documentation, not a skill, so the catalog check does not require an
entry here for it.

## Template

```markdown
<!-- crew-skill
owner: <role from agents/roles/, or any>
stacks: <stack notes that apply, or any>
-->

# <Outcome>

Scope: <what this covers>. Not in scope: <what it must not touch>.
Owner role: <role from agents/roles/>.

## Inputs

- <files, env vars, prior state>

## Steps

1. Run `<command>`; expect <output>.
2. Edit `<file>` so that <observable result>.

## Done when

- `<command>` exits 0 and <check> shows <expected output>.
- `./scripts/verify.sh` passes.
```
