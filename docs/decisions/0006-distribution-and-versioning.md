# 0006. Distribution as a git template, versioned with tags

- Status: superseded by [0009](./0009-hiring-as-a-pinned-crew.md); the tag, changelog and mirror rules still stand
- Date: 2026-12-09

## Context

Adopters copy the tree once and then live with that copy. Without versions there
is no way to ask "what changed since I copied this", and every change the
template makes is invisible to everyone who already adopted it.

A CLI scaffolder (`create-agentic-team`) would be a nicer first five minutes and
a second product: its own release process, tests, and failure modes.

## Decision

Distribute as a **git template repository** with **SemVer tags** and a
`CHANGELOG.md` written for **adopters**, not for us: each entry says what a copy
must change, not what changed here. Tag the first release at the readiness
sign-off; the tag is the human release gate, and `.template-version` recorded the
version a copy was taken from.

One canonical repository; if [0004](./0004-hosting-and-default-branch.md) needs a
second host, mirror it. The mirror is never edited.

## Consequences

- Upgrades are diff-and-apply, so the changelog must be honest about
  template-only files — including this README, `docs/template-history/` (which
  holds the retired decision log), and anything under `agents/` an adopter is
  meant to rewrite.
- Tags are the only upgrade boundary. A change that lands without a version bump
  is, in practice, invisible.
- The scaffolder is deferred, not rejected. Revisit when adoption volume makes
  the copy-me step the actual bottleneck.
- No publishing infrastructure, registry account, or release credential is
  needed, so nothing here creates a new secret to manage.

## Update: delivery as a configured crew folder (2026-12-10)

[0007](./0007-crew-as-subfolder.md) added a crew folder with a `roster.conf`
roster, delivered by submodule, `git clone` or plain copy.
[0009](./0009-hiring-as-a-pinned-crew.md) now supersedes the copy model itself: a
host hires the crew and upgrades by moving the pin, so the diff-and-apply
consequences above describe only the `0.1.0` era. The tag-as-upgrade-boundary
and host-facing changelog rules still apply. The project is **Roleworks**, the
folder `roleworks/` and the roster `roster.conf`; names and layout are recorded
in [0007](./0007-crew-as-subfolder.md).
