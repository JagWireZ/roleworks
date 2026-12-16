# Context budget

What an agent loads before it starts, and the ceiling on it. Not in scope:
harness settings, model choice, or the cost of a task
([`guardrails.md`](./guardrails.md) §8).

## The rule

A document is loaded only by the role that needs it. The always-loaded set is the
contract, the roster, the skill toggles and the one page of rules for that role;
a skill, workflow or decision record is pulled in only when the task names it.
That is why skills are opt-in: loading the whole library to change one handler
spends the budget the task needs.

## Measured always-loaded set

Line counts from `wc -l` on this tree. A host's `AGENTS.md` starts as the scaffold
below; its `roster.conf` and `skills.conf` are the installer's defaults.

| Role | Files | Lines |
| --- | --- | --- |
| Captain | `AGENTS.md` (227) + `roster.conf` (30) + `skills.conf` (94) + `CREW.md` (209) + `docs/guardrails.md` (308) | 868 |
| Builder | `AGENTS.md` + the brief + its one skill + `docs/guardrails.md` §2/§8 | ~320 |
| Inspector | `AGENTS.md` + the brief + `agents/skills/roles/review-diff.md` + `docs/guardrails.md` §2 | ~270 |

The Builder and Inspector rows are approximate: the brief is written per task and
the section slices are not whole files. Each loads only the skill the Captain
named. The Inspector reads the diff, not the tree.

## Budget

| Budget | Ceiling | Today | Restoring headroom |
| --- | --- | --- | --- |
| `agents/templates/AGENTS.host.md` | 240 lines | 227 | Move host detail to `docs/hiring.md` and link it |
| Captain's set | 920 lines | 868 | Link detail instead of restating it |

The Captain's set is the scaffold, the installer's default `skills.conf`
(94 lines), its `roster.conf` (30 lines), `CREW.md` and `docs/guardrails.md`.
Forty of the 920 are reserved for `roster.conf`, so the three crew-owned files
plus the installer's `skills.conf` template may not exceed 880 lines
(227 + 308 + 209 + 94 = 838).

The ceilings moved from 200/800 in the closeout work: the host scaffold,
`CREW.md` and `docs/guardrails.md` gained the required Captain closeout report,
the evidence/coverage-boundary contract, fresh-session requirements and the
handoff fallback. The rules are always-loaded by design, so hiding them behind a
link would weaken the gate rather than save context; the raise and the measured
cost are recorded here instead.

`scripts/selftest.sh` enforces both numbers with `wc -l`: a page that grows the set
beyond a ceiling fails the crew's own suite instead of degrading it silently. Pages
outside the set are not loaded until a task names them, so they can be long.

## Raising a budget

A ceiling moves in the same change that needs it, and says which role's set grew,
by how much, and what was removed or moved behind a link. A raise with no offset
is worth a decision record in `docs/decisions/`.
