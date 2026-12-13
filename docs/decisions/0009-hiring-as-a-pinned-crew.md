# 0009. A host hires the crew: a pinned folder and a one-shot installer

- Status: accepted
- Date: 2026-12-11

## Context

[0006](./0006-distribution-and-versioning.md) delivers the project as a template a
host copies, upgrading by diff-and-apply. [0007](./0007-crew-as-subfolder.md)
replaced that with a crew folder, a `roster.conf` roster and a `crew-local/`
overlay, but left the first five minutes manual: `agents/templates/AGENTS.host.md`
and `agents/templates/verify.host.sh` are hand-copied to fixed host paths, and
`roster.conf` is written by hand from the example in `docs/crew-config.md`. A
hand-written roster can disagree with the pin, and none of it tells an arriving
agent to staff a task through the crew at all — the launcher describes a layout
but never launches.

[0007](./0007-crew-as-subfolder.md) deferred a scaffolder to avoid a second
product. That deferral is what the gap costs: three known files and one
validated config are exactly the kind of thing a script gets right and a human
copies wrongly.

## Decision

**Two forms, one layout.** A host gets the crew as `roleworks/` either as a git
submodule pinned to a tag (preferred, because an upgrade is a pin move) or as a
copied checkout with its `.git` removed. The copy form exists for hosts that do
not use submodules; both leave the same folder, and nothing in the crew may
depend on being a submodule or on having git history.

**The installer is `scripts/hire.sh` in the crew, run once.** It resolves
`PROJECT_ROOT` like every other script, takes `crew_version` from the pinned
crew rather than from a bundled template, and writes the host's owned files:

- `roster.conf` — created from the documented default roster, never overwritten.
- `scripts/verify.sh` — copied from the host wrapper, never overwritten.
- `AGENTS.md` — written whole if absent, or merged as a marked
  `<!-- roleworks:begin/end -->` block when the host already has one.
- `crew-local/` — never created; it exists only when a host adds an override.

`--dry-run` prints every file and change and writes nothing. The installer makes
no commit, needs no network, and has **no upgrade duty**: moving the pin upgrades
the crew, and a changelog entry says when a host-owned file needs a hand edit.
The same steps stay documented as a manual equivalent for a host that will not
run a script.

**The launcher states the entry rule.** The host's `AGENTS.md` says that a task
in this repository is staffed through the crew: read `roster.conf`, resolve the
enabled roles and their skills, load the crew's Dispatcher and Captain contracts
and hand off as those say. It names paths, never procedures — procedures live in
the crew and change with the pin.

**The roster selects; the overlay extends.** `roster.conf` still holds no project
facts ([0007](./0007-crew-as-subfolder.md)). Roles and skills the crew does not
ship are added in `crew-local/` at the crew's relative paths and then named in
the config; the crew folder itself is never edited. A repository with a
compliance requirement is the worked case: a `security` role and a `hipaa-review`
skill in `crew-local/agents/roles/` and `crew-local/agents/skills/`, with
`roles=... security` and `skills.security=hipaa-review` in `roster.conf`. A skill
that proves useful to more than one host belongs upstream in the crew instead,
which is a contributing change, not a host edit.

**Copy-me is retired as the story.** `README.md`, `CREW.md` and
`docs/architecture.md` describe hiring a pinned crew, not copying a template;
`0006`'s copy-and-diff delivery is superseded in part, while its tag-as-upgrade-
boundary and host-facing changelog rules stay in force.

## Consequences

- The README quickstart becomes: add the crew, run `scripts/hire.sh`, verify.
  Copy-by-hand survives only as the documented alternative.
- `scripts/hire.sh` is bash over the existing tools, so it adds no dependency
  ([0003](./0003-dependency-and-license-policy.md)). `selftest.sh` gains host-mode
  cases: a fresh install, an existing `AGENTS.md` that gains the marked block, an
  existing `roster.conf` left untouched, a missing crew folder refused, and
  `--dry-run` writing nothing.
- `agents/templates/` keeps its name for now but its files become installer
  inputs, not copy-me instructions; the `bootstrap-project` skill is retired in
  favour of the installer.
- Extra roles and skills are a supported, documented host action in the overlay,
  not a reason to fork.
- Renaming `.template-version` and `docs/template-history/` stays separate work;
  nothing here depends on it.

## Update: scope decisions from the documentation review (2026-12-11)

The "template → hired crew" review left four points open. They are settled here,
and every document written after this point follows them:

- **Delivery forms.** A submodule pinned to a tag is the way to hire. A copied
  checkout with its `.git` removed stays supported for hosts that do not use
  submodules. Cloning the repository *inside* a host is no longer documented: git
  records an embedded repository, which looks like a submodule without being
  one, and `0.1.0`'s copy-the-whole-tree model is retired.
- **Names stay for now.** `agents/templates/`, `.template-version` and
  `docs/template-history/` keep their names. Only `agents/templates/` is
  installer input a host sees; the other two are crew-internal and are described
  as such wherever a host reads about them. A rename is separate work.
- **No host product directories.** The crew repository ships no `src/` or
  `tests/`. A host owns both, and `verify.sh` discovers the host's tooling from
  the host root.
- **The copy-era installer is gone.** `agents/skills/bootstrap-project.md` is
  deleted; `scripts/hire.sh` replaces it, and no skill installs the crew.
- **Update (Unreleased).** The tag is now the only version: `.template-version`
  and the `crew_version` key are gone, and `hire.sh` recognises a crew checkout
  by `CREW.md`. The delivery forms above are unchanged.
