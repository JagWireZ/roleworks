# Decision records

One file per decision, named `NNNN-short-title.md`. Copy the template below when
adding one. Record decisions that are expensive to reverse or that future readers
would otherwise second-guess.

Index:

| #    | Title                                  | Status   |
| ---- | -------------------------------------- | -------- |
| 0001 | Record architecture decisions           | accepted |
| 0002 | Secret scanning with gitleaks           | accepted |
| 0003 | Dependency and license policy           | accepted |
| 0004 | Hosting and default branch              | accepted |
| 0005 | First project stack                     | accepted |
| 0006 | Distribution and versioning             | accepted |
| 0007 | The crew is a configurable subfolder    | accepted |
| 0008 | Roles are named by call sign            | accepted |
| 0009 | A host hires the crew                   | accepted |
| 0010 | Entry rule and role banners             | accepted |
| 0011 | The review loop closes through Captain  | accepted |
| 0012 | Every prompt is a task, and the gate is mechanical | accepted |
| 0013 | Skills are enabled with explicit toggles in skills.conf | accepted |
| 0014 | A task is not complete without a Captain closeout report | accepted |
| 0015 | Fresh-session roles and the handoff fallback | accepted |
| 0016 | Host-owned CI adapter templates         | accepted |
| 0017 | Scanner strictness transition           | accepted |

## Template

```markdown
# NNNN. Title

- Status: proposed | accepted | superseded by NNNN
- Date: YYYY-MM-DD

## Context

What forces are at play? What constraints or requirements led here?

## Decision

What we are doing, stated in one or two sentences.

## Consequences

What becomes easier, what becomes harder, and what we are now committed to.
```

## 0001. Record architecture decisions

- Status: accepted
- Date: 2026-12-08

### Context

Agents and humans join the repository with no shared memory. Choices that live
only in chat history get relitigated or silently reversed.

### Decision

Every irreversible or surprising technical choice is written to
`docs/decisions/` as a short record and linked from `docs/architecture.md`.

### Consequences

A small ongoing writing cost; in exchange, the reasoning survives and agents can
check precedent before changing course.
