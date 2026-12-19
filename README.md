# Roleworks

*Your software crew, from build to launch.*

![The Roleworks crew of robots working at a conference table](./docs/images/team.png)

Roleworks is a crew of AI coding agents you hire into a project you already
own. You pin it as a `roleworks/` git submodule and run one installer; the
project gains a written contract for agents, checkable guardrails, and staffed
roles that hand work to each other.

It ships no product code, no stack and no pipeline. Those stay yours.

## What is enforced

<!-- guardrails:begin -->
| Area | Enforced | Documented / advisory |
| --- | --- | --- |
| 1. Scope | Dependency licenses stay inside the allow-list; Changes stay inside the task's declared paths | Stay in scope; No unrequested dependencies, services or infrastructure |
| 2. Blast radius | — | Repository-confined; No history surgery; Irreversible external effects need a human gate; Destructive commands are never run to "clean up" |
| 3. Secrets and data | Secret scanning; History secret scan schedule | No secrets in the repo; No real user data in fixtures, tests or logs |
| 4. Truthfulness | Review findings are evidenced and nits capped at five; Reports state what a check establishes | Never claim a check you did not run; No false "done"; No weakening of checks to make them pass; Unverified is stated as unverified; No aggregate omission; Inspector claim check |
| 5. Verification | One entry point; The project layout is the host's to define; A green run names what it did not prove; A Size: small brief stays within small_diff_limit= changed lines (default 200); Pre-commit hook running verify.sh | Any pipeline runs the same command; A required gate blocks merges; Work in your own files, not in the crew folder |
| 6. Knowledge | The Captain writes the closeout report; Handoff slots are fixed | Decisions are recorded; Docs change with the code; Handoffs carry artifacts; Task artifacts have one home; Mid-task verification; The handoff banner names the actor; A blocked agent stops and reports |
| 7. Team | Every prompt is a task; Committed product changes carry their brief; Protected paths need a listed owner when CODEOWNERS exists; Handoff fallback when sub-agents are unavailable; The Captain opens and closes the review; Delegation is opt-in and off by default; The role floor holds | Inspector is not the author; Sentinel and Scout get fresh sessions; The Captain assigns the roles; Skills are named; Roles come from the config |
| 8. Tool use and cost | — | Free; Ask first; 3 attempts; 40 agent turns; A daily spend cap |
<!-- guardrails:end -->

The table is generated from [`docs/guardrails.md`](./docs/guardrails.md) by
`scripts/gen-guardrail-summary.sh`; `docs` in `verify.sh` fails when it is stale.

## How it works

```
Captain → Builder → Gauntlet → Inspector → Scout → (human gate) → Dispatcher
```

- **Roles are staffed, not assumed.** `roster.conf` names the team, and the
  Inspector is never the author of the change it reviews.
- **Every handoff is an artifact** — a brief, a build report, a test report,
  review notes, a risk report or an acceptance report. The Inspector's report
  goes back to the Captain, who writes the closeout `report.md` and records the
  outcome in the assembly log. A clean committed worktree without that closeout
  is still an open task. Nothing moves on a verbal summary.
- **One command decides "done".** `./scripts/verify.sh` runs the project's checks
  and the crew's. A skipped check is printed under `NOT PROVEN:`; nothing is
  called enforced without a command that proves it.

## Hire it

```bash
cd my-project
git submodule add https://github.com/JagWireZ/roleworks.git roleworks
git -C roleworks checkout "$(git -C roleworks describe --tags --abbrev=0)"
bash roleworks/scripts/hire.sh
$EDITOR AGENTS.md                 # fill in your layout and commands
./scripts/verify.sh
```

Starting from nothing? Make the repository first, then run the same steps:

```bash
mkdir my-project && cd my-project
git init
git submodule add https://github.com/JagWireZ/roleworks.git roleworks
git -C roleworks checkout "$(git -C roleworks describe --tags --abbrev=0)"
bash roleworks/scripts/hire.sh
./scripts/verify.sh
git add -A && git commit -m "chore: hire the crew"
```

`hire.sh` writes five host-owned files once and never overwrites them:
`AGENTS.md` (the contract agents load), `roster.conf` (the roster),
`skills.conf` (the skill toggles), a thin `scripts/verify.sh` (the gate) and
one marked block in `.gitignore` for task scratch. Optionally it writes one CI
adapter file when `--with-ci github|gitlab` is passed, from
`agents/templates/ci/`; without the flag it writes nothing CI-related and prints
the manual copy step. Commit them with the submodule — a pin without the wrapper and the
contract fails its first check. Then make `verify` a required status check with
the checklist in [`docs/branch-protection.md`](./docs/branch-protection.md).

It refuses a host it cannot hire correctly, and then writes nothing: a folder
that is not a git repository root, a crew folder that is not a direct child of
it, or an existing `scripts/verify.sh` it did not write. Put your own checks in
`scripts/verify.d/`; the wrapper runs them.

Not using submodules? Copy a tagged checkout into `roleworks/` instead; the
commands are the same. Full host story: [`docs/hiring.md`](./docs/hiring.md).

## Use it

1. Describe the change to **Captain**. It writes the task brief in
   `.crew/tasks/<task>/brief.md` with scope, assigned roles and acceptance
   criteria.
2. Each role you staff works from that brief and hands off its artifact;
   Inspector, Sentinel and Scout run in fresh sessions, or write a forwardable
   pending handoff when the harness cannot start one.
3. Captain writes `.crew/tasks/<task>/report.md` and the closing row in
   `assembly.md` in the same step.
4. Run `./scripts/verify.sh` at closeout before anyone says "done".
5. Humans keep deploy, push, publish and spend.

Configure the team and its limits in `roster.conf` and toggle available skills
`on`/`off` in `skills.conf` ([schema](./docs/crew-config.md)); add
project-specific roles and skills in the optional `crew-local/` overlay rather
than editing the crew folder.

## Upgrade

Moving the pin **is** the upgrade:

```bash
git -C roleworks fetch --tags
git -C roleworks checkout <tag>
./scripts/verify.sh
```

[`CHANGELOG.md`](./CHANGELOG.md) says what each version expects of host-owned
files. Policy: [`docs/compatibility.md`](./docs/compatibility.md).

## Learn more

| I want to… | Read |
| --- | --- |
| hire it, or know who owns what | [`docs/hiring.md`](./docs/hiring.md) |
| know what agents may and may not do | [`docs/guardrails.md`](./docs/guardrails.md) |
| configure the roster | [`docs/crew-config.md`](./docs/crew-config.md) |
| start with a minimal crew for small changes | [`docs/minimum-crew.md`](./docs/minimum-crew.md) |
| let a role delegate to workers (opt-in) | [`docs/delegation.md`](./docs/delegation.md) |
| meet the roles | [`docs/meet-the-team.md`](./docs/meet-the-team.md) |
| connect my harness | [`docs/harness-interop.md`](./docs/harness-interop.md) |
| set up a pipeline | [`docs/ci-contract.md`](./docs/ci-contract.md) |
| protect the default branch | [`docs/branch-protection.md`](./docs/branch-protection.md) |
| report a bug or contribute | [`docs/contributing.md`](./docs/contributing.md) |
| cut a release | [`docs/releasing.md`](./docs/releasing.md) |
| see what changed | [`CHANGELOG.md`](./CHANGELOG.md) |

The repository layout is [`CREW.md`](./CREW.md), this project's own contract —
not a host's, and not something a hired project needs to read.

## Status

Pre-1.0 and usable. The checks need `bash`, `git` and standard POSIX tools on
Linux x86_64 (Windows via Git Bash or WSL). The skills library has been proven
on one stack — TypeScript on Node with Vitest — and marks every skill `Draft`
elsewhere. [`docs/releasing.md`](./docs/releasing.md) explains how a version is
tagged; pin a tag, never a branch.
