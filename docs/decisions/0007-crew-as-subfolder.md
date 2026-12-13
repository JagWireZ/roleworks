# 0007. The crew is a configurable subfolder of a host repository

- Status: accepted; role names and the role floor's identifiers superseded by [0008](./0008-role-call-signs.md); the deferred scaffolder is now the installer in [0009](./0009-hiring-as-a-pinned-crew.md)
- Date: 2026-12-10

## Context

The template is adopted by copying the whole tree
([0006](./0006-distribution-and-versioning.md)), and every script assumes it
runs at the repository root. That has three costs:

- Every adopter forks the tree, so an improvement reaches them only by manual
  diff-and-apply.
- A copy carries its own `AGENTS.md`, which a host copy sits below; the "deeper
  file wins" rule in that contract means the crew's own maintenance contract can
  override the host's.
- One library cannot serve many repos with different stacks, because staffing
  and skill selection are hard-coded prose.

## Decision

**Layout.** A host project carries the crew as a folder with a fixed, visible
name, plus the four small files it owns:

```
my-project/
├── AGENTS.md            # thin host contract: names the crew, the config, verify
├── roster.conf          # the roster: roles, skills per role, stack notes, version
├── scripts/
│   └── verify.sh        # thin wrapper: set PROJECT_ROOT, exec roleworks/scripts/verify.sh
├── crew-local/          # optional overlay: project-specific roles and skills
└── roleworks/           # Roleworks: submodule, clone or plain copy
    ├── agents/
    ├── docs/
    └── scripts/
```

The names `roleworks/`, `roster.conf` and `crew-local/` are fixed
because the config and both contracts reference them. They stay visible and are
not `.agents/`, which the community skills installer (`npx skills add`) already
owns.

**Delivery.** A git submodule is the recommended form; `git clone` and a plain
copy are supported with the identical layout. Nothing in the crew may depend on
being the repository root or on having its own git history: scripts resolve a
`PROJECT_ROOT` (environment variable wins, else the parent of the script folder)
and run every git call as `git -C "$PROJECT_ROOT"`.

**Config scope.** `roster.conf` defines the agent team only — enabled roles,
skills per role, `skills.all`, stack notes, the crew version, the folder names,
and run limits. It holds no project facts, no secrets, no URLs or paths outside
the project. Project facts belong in the host's own `docs/`.

**Config format.** `roster.conf` holds one `key=value` per line, `#`
comments, values space-separated. Unknown keys, duplicate keys and malformed
lines fail. The format is parseable by the repo's bash tooling and by `node`
without a new dependency
([0003](./0003-dependency-and-license-policy.md)).

**Skill resolution.** The Orchestrator reads the config first, resolves each
enabled role's skills (`skills.all` plus `skills.<role>`, overlay precedence)
and names exactly those skills in every task brief. Sub-agents may read the
config to verify the brief, but do not each interpret it. A skill declares its
owner role and the stacks it applies to in a small header block at the top of
its own file; that block is what the validator reads.

**Roles.** Roles come from the config, subject to a floor the config cannot
remove: a `reviewer` must be enabled whenever an `implementer` is, and the
Reviewer is never the author of the change under review. This replaces the
former "all seven roles are staffed" rule.

**Guardrails.** The config may tighten limits freely. Loosening one is an
explicit, called-out change, never silent. The five human gates (deploy/publish,
push to a shared branch, release/tag, spend, migration against real data) and the
ceilings on `max_attempts` (3) and `max_turns` (40) are not configurable.

**Overlay.** Project-specific roles and skills live in `crew-local/` at the same
relative paths as the crew. A name present in both resolves to the overlay. The
crew folder itself is never edited, so the pin stays clean and upgrades are
trivial.

**Validation.** `scripts/check-crew.sh` validates the host config and is wired
into `verify.sh` as the `crew` check: a missing role, skill, stack note or crew
folder, a Reviewer-floor breach, a limit above the ceiling, or a malformed line
fails the build. With no config it reports `skipped` (exit 3) — never a pass.
`PROJECT_ROOT` decides which config is validated.

**Nested contract.** This repository's maintainers' contract is renamed from
`AGENTS.md` to `CREW.md`, and a host-facing template ships as
`agents/templates/AGENTS.host.md`. A host checkout of `roleworks/` therefore
contains no `AGENTS.md`, and the host's root `AGENTS.md` is the only contract an agent
loads. The crew's `selftest.sh` runs in the crew repo only and is not wired into
a host's `verify.sh`.

## Consequences

- One pinned crew folder serves many hosts; upgrades are pin-and-replace (move
  the submodule SHA or tag) instead of diff-and-apply.
- The host grows four small owned files plus an optional overlay, and two
  contracts exist in two places — but only one, at the host root, is a contract
  an agent reads.
- Config validation is Enforced by `check-crew.sh`; role floors, skill
  resolution and the tighten-only rule remain Documented where no command proves
  them, and must be labeled that way.
- The crew's scripts now have a second base (the parent of `scripts/`, or
  `PROJECT_ROOT`), so every check gains a host-mode path that needs its own
  regression case.
- The `init` scaffolder stays deferred
  ([0006](./0006-distribution-and-versioning.md)); it can build on this layout
  later.
- Every path and command this decision adds must be documented in `CREW.md`,
  `README.md` and `CHANGELOG.md` in the change that adds it.

## Names

The names above are final: the project is **Roleworks**,
its crew folder is `roleworks/` and the host roster is `roster.conf`, with
`crew-local/` for the overlay. An earlier draft of this decision used different
names; nothing was tagged or published under them, so there is no alias to keep
and no migration to document.
