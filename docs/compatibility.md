# Compatibility and support policy

A host pins one crew version and upgrades by moving the pin
([`hiring.md`](./hiring.md)). This page says what a version number promises, what
a minor may change in a host-owned file, and what a mismatch means.

## Versioning

[`CHANGELOG.md`](../CHANGELOG.md) is written for hosts: each entry says what a
host must do when it moves the pin. Tags are the only upgrade boundary — a change
without a tag is invisible to a host. How a tag is gated and published:
[`releasing.md`](./releasing.md).

| Bump | May contain | What a host must do |
| --- | --- | --- |
| **Major** | A breaking change to the host contract: a renamed or removed `roster.conf` or `skills.conf` key, a changed default, a removed role or skill, a required new host-owned file, a renamed crew path | Read the upgrade notes and make the change with the pin move |
| **Minor** | New roles, skills, stack notes, checks, docs and optional keys with safe defaults | Nothing, unless the changelog says a host-owned file needs a hand edit |
| **Patch** | Fixes to messages, docs and checks that change no interface | Nothing |

`0.x` is pre-1.0: a minor release may still break the host contract, and the
changelog entry is then the authority. Every breaking change is marked
**Breaking**.

## What a minor may change in `roster.conf` and `skills.conf`

A minor may add a key or skill toggle with a default that preserves current
behavior, add values a host can opt into, add checks and optional scanners, and
change prose, messages and docs.

A minor may not rename or remove a key or change its meaning, change `crew_dir`
or `overlay_dir` defaults, require a new host-owned file without saying so under
**Upgrade notes**, or raise the `max_attempts` (3) or `max_turns` (40) ceilings.

## One crew version per host

The tag checked out in `roleworks/` **is** the version. No file records it and
no config declares it, so there is no range syntax and no compatibility window:
`git -C roleworks describe --tags` names what a host is running.

- **No config** reports `skipped` (exit 3) and is never a pass.
- **A local edit** to a tracked crew file is the host's own business; it is
  simply replaced when the pin moves.
- **`crew_version`** in an older `roster.conf` is accepted and ignored.

## Requirements

The checks need `bash`, `git` and standard POSIX tools on Linux x86_64. Windows
needs Git Bash or WSL. Optional checks report `skipped` — never `pass` — when
their binary is absent: `gitleaks` for secrets; `go-licenses`, `pip-licenses` or
`cargo-deny` for non-Node licenses. `scripts/install-scanners.sh` installs the
pinned `gitleaks` when the host runs it (`hire.sh` never does).

**Scanner strictness transition.** This minor is the warning release: a skipped
scanner prints `SCANNER WARNING` and the run still exits `0`; set
`REQUIRE_SCANNERS=1` to fail now. The next minor makes strict scanner mode the
default unless `ALLOW_SKIPPED_SCANNERS=1` is set, and is marked **Breaking** in the
changelog with the migration note
([`decisions/0017`](./decisions/0017-scanner-strictness-transition.md)).

## Platform matrix and known gaps

Linux x86_64 is the tested platform (the selftest and clean-host flows run
here). Windows through Git Bash or WSL is expected to work for `verify.sh`, but
a Windows CI matrix job is not yet enabled; `scripts/install-scanners.sh`
supports Linux and macOS x86_64/arm64 only and refuses other platforms, so
gitleaks must be installed separately on Windows. The skills library is proven
on TypeScript/Node/Vitest; a second Python/pytest example stack is still pending
the separate example repository (workstreams 6 and 7b). These are recorded gaps,
not claimed passes.

## Deprecation

1. It is listed under **Deprecated** in the changelog, with the replacement.
2. It keeps working for at least one minor release after that notice.
3. It is removed in a major release, with an upgrade note naming the replacement.

A path a host owns (`AGENTS.md`, `scripts/verify.sh`, `roster.conf`,
`skills.conf`) is never removed this way: it is written once and belongs to the
host. Only the crew's own
inputs and interfaces follow this policy.

## 1.0 exit criteria

The project stays pre-1.0 until all of these hold:

- A pull request on a host project cannot merge unless `verify.sh` passes with
  all scanners present, and the branch-protection recipe is verified live.
- A committed product change without `Crew-Task:` fails in CI from a fresh clone
  (strict trailer mode, not only warning mode).
- Scanner strict mode is the default (with the documented opt-out), not a
  warning release.
- A published GitHub Release exists for the current tag, and the README install
  block has no placeholders.
- The README enforcement table matches `docs/guardrails.md` and a check keeps it
  in sync.
- CODEOWNERS protection is documented and verified where configured; `verify.sh`
  exit codes are stable.
- A worked example repository shows a passing and a failing task with real
  artifacts.
- Delegation is off by default and `check-delegation.sh` catches overlapping
  scopes and missing evidence when enabled.
- The Windows (Git Bash) and Linux CI matrix runs, and its status is recorded
  here.

## Support

Pre-1.0, maintained in the open. No support window, no LTS tag, no back-porting:
the supported version is the latest tag, and the fix is to move the pin. Report a
bug with [`contributing.md`](./contributing.md).
