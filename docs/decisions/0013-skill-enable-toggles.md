# 0013. Skills are enabled with explicit toggles in `skills.conf`

- Status: accepted
- Date: 2026-12-15

## Context

`roster.conf` configured skills as `skills.<role>=...` lists next to the role
and limit keys. With ten skills that was manageable; with the tiered library now
carrying 76 skills, adding or removing one meant finding the owning role's line
and editing a list, and disabling a skill was easy to get wrong (a typo or a
missed role line silently removed it). The owner was effectively duplicated in
two places: the skill's `owner:` header and the `skills.<role>` key.

## Decision

Skills move to their own host-root file, `skills.conf`. One line per available
skill: `<name>=on` or `<name>=off`; a missing line is `off`. `roster.conf` keeps
the team (roles, stack notes, layout, limits, model labels) and no longer
accepts `skills.all` or `skills.<role>`. `scripts/check-crew.sh` validates both
files in the `crew` check and can print the enabled list with `--print skills`.
`scripts/hire.sh` writes `skills.conf` from
`agents/templates/skills.host.conf`, which lists every skill with its default
toggle: all core, role-craft and generic domain skills on; the compliance
regimes (`hipaa`, `fedramp`, `soc2`, `pci-dss`, `gdpr`, `iso-27001`,
`cis-controls`) off until a project opts in.

The skill's `owner:` header remains the authority for which roles may load an
enabled skill. An enabled skill whose owner roles are not staffed is simply
unavailable, not a configuration error.

## Consequences

- Enabling or disabling a skill is one identifiable line edit, and the whole
  available set is visible in one file.
- Existing hosts must move their `skills.*` lists into `skills.conf`; the
  validator refuses the old keys and names `skills.conf` in the message. Under
  `0.x` this is a **Breaking** change, recorded in the changelog.
- The default file is larger than the old roster (about 85 lines), but the
  Captain's always-loaded set stays inside its 800-line ceiling
  ([`context-budget.md`](../context-budget.md)).
- A new skill in the crew is off on an existing host until its line is added or
  the host template is refreshed; new hosts get the defaults from `hire.sh`.
