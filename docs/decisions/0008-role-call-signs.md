# 0008. Roles are named by call sign

- Status: accepted
- Date: 2026-12-11

## Context

The roster was named by craft: `orchestrator`, `implementer`, `tester`,
`reviewer`, `security`, `docs-keeper`, `release`. Those words describe a job but
not a teammate, and a team of abstract nouns is harder to staff, address and
remember than a team of named roles. The craft still has to be stated
once, in the catalog, so a new reader knows what each call sign does.

## Decision

Roles carry a call sign as their identifier and their craft as a description:

| Call sign | Role |
| --- | --- |
| `captain` | Orchestrator |
| `builder` | Implementer |
| `gauntlet` | Tester |
| `inspector` | Reviewer |
| `sentinel` | Security |
| `scribe` | Docs keeper |
| `scout` | User acceptance tester |
| `dispatcher` | Release |

The call sign is lowercase everywhere a machine reads it: the file is
`agents/roles/<call-sign>.md`, `roster.conf` enables `roles=captain builder …`,
and each skill's `owner:` header names the call sign. The Inspector floor is
unchanged in meaning: `builder` without `inspector` fails the `crew` check, and
the Inspector is never the author of the change under review.

## Consequences

- `docs/template-history/` keeps the old craft names: it records how the
  template was built, not the current roster.
- An adopter's existing `roster.conf` must rename its roles and `skills.<role>`
  keys, and any overlay skill header must rename its `owner:` value; until then
  the `crew` check fails on a missing role file or an owner that names no
  enabled role.
- No alias is kept. Two names for one role is exactly the duplication this
  repository avoids elsewhere, and there is no released config to migrate.
- This record supersedes §7 and the staffing prose of
  [0007](./0007-crew-as-subfolder.md) where they name a role.
