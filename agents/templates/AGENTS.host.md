# AGENTS.md

Scaffold: `scripts/hire.sh` copies this file to a host project's root as
`AGENTS.md` and replaces every `<project>` and `<crew>` below. Copy it once, when you hire the
crew; do not re-copy it on upgrade. In the crew repository it is installer input
only; see `CREW.md` for the crew's own contract.

This is the contract for any AI agent working in **<project>**, and the only
contract loaded here. Read it first, then `roster.conf`, `skills.conf`, the task
brief, and the crew's `docs/guardrails.md`.

The crew — roles, skills, workflows and the check scripts — lives in
`roleworks/`, a pinned copy of Roleworks (a git submodule by
preference). It is vendor content: read it, never edit it. Project-specific roles
and skills go in the optional `crew-local/` overlay, at the same relative paths;
a name present in both resolves to the overlay.

Task scratch — briefs, build reports, test reports and review notes — goes in
`.crew/tasks/<task>/` at this root, outside the crew folder: git-ignored by the
block `scripts/hire.sh` adds to `.gitignore`, never committed, and lost on a
clone. Durable decisions belong in this project's `docs/decisions/`.

The folder is **pinned to a tag**. Upgrading means moving that pin in this
project, not editing the folder: an edit to a tracked file there is replaced on
the next pin move. `git -C <crew> describe --tags` names the version you are
running, and `roleworks/CHANGELOG.md` says when a host-owned file needs a hand
edit. What the crew owns versus what this project owns, and what to read first:
`roleworks/docs/hiring.md`.

## Layout

```
<project>/
├── AGENTS.md              # this contract (start here)
├── roster.conf            # the agent team: roles, stack notes, limits
├── skills.conf            # skill toggles: <name>=on|off (missing = off)
├── scripts/
│   └── verify.sh          # thin wrapper: sets PROJECT_ROOT, runs the crew's verify
└── roleworks/             # the crew: agents/, docs/, scripts/
```

`crew-local/` appears only if you create the overlay. Add your own top-level
directories to this block as they appear: `check-docs.sh` in host mode requires
every path named here to exist, and prints a notice for a top-level folder this
block does not name. List every top-level folder in `layout=` in `roster.conf`
when you want an unlisted one to fail instead. The optional overlay and the crew
folder are never required here.

## Commands

Only one command is guaranteed to exist. Run it before claiming work is done:

```bash
./scripts/verify.sh      # runs the checks this project and its crew actually have
```

`bash scripts/verify.sh` is the same command, for a copy that lost the executable
bit. Use `./scripts/verify.sh` in docs and reports.

It runs the crew's checks against this project and discovers the project's own
tooling. Optional checks report `skipped` when they cannot run; a skip is never a
pass, and the verdict prints each one under `NOT PROVEN:`. `REQUIRE_TOOLING=1`
turns a run with no project check into a failure, `REQUIRE_SCANNERS=1` a skipped
secrets or license scan; `--list` /
`--only <check>` select checks. Add your own checks in `scripts/verify.d/`
(name-ordered `*.sh`, exit 0 ok / 3 skipped / anything else failed); do not edit
the wrapper.

## The routing gate

Every prompt is a task, and every task goes through the Captain before anything
else happens. There is no size exemption, no "quick fix" path, and no prompt
exempt because the answer seems obvious.

The gate is mechanical, in this order:

1. `.crew/tasks/<task>/brief.md` exists before the first edit to a tracked file.
2. For a change: `.crew/tasks/<task>/build-report.md` exists and
   `bash roleworks/scripts/check-handoff.sh` exits 0 before the turn ends.
3. A change to tracked files has `review.md` from a session that did not write
   it before the task is called done.
4. `.crew/tasks/<task>/assembly.md` carries the Captain's closing row.
5. `./scripts/verify.sh` exits 0, or the failure is reported. In a host it runs
   the `task` check, which fails while tracked files differ and no open brief
   exists.

If you have already edited tracked files and no brief exists, stop. Write the
brief, say in the final message that the work started out of process, and do not
present it as complete.

## First change

Do this once, before the first task. It takes one short session. This setup is
itself a task: the Captain writes the brief first, naming `AGENTS.md`,
`docs/architecture.md` and `scripts/verify.d/` as its declared paths.

1. Fill in the layout above and the commands below for this project.
2. Write `docs/architecture.md`: what this project is, and how its parts fit.
3. Wire the project's own lint, typecheck and test commands, then make
   `REQUIRE_TOOLING=1 ./scripts/verify.sh` exit `0`. Until then a green run only
   proves the crew's own checks.
4. Run `./scripts/verify.sh` and keep the verdict in your first report. Every
   check it did not run is printed under `NOT PROVEN:`.

## Working as a team

Agents are staffed by the roles enabled in `roster.conf`; the
Captain reads that file and `skills.conf`, resolves each role's enabled skills
and names them in the task brief. An `inspector` is required whenever a
`builder` is enabled, and the Inspector is never the author of the change under
review.

```
Captain → Builder → Gauntlet → Inspector → Scout → (human gate) → Dispatcher
```

**Every request goes through the Captain first, without exception.** "Request"
means the prompt itself, whatever it contains: a feature, a bug, a question, a
review, a one-line fix, a documentation tweak. Small is not an exemption. A
five-line change gets a brief, a build report and an independent review like any
other; a session that decides the process is "overkill" has made the decision the
process exists to prevent. Do not ask which role you are, and do not wait to be
told. Then read `roleworks/agents/roles/<role>.md` and do what it says. An agent
holds one role at a time and names each role it takes — never Builder with
Inspector.

**Route the work, then carry it on.** No edit to a tracked file happens before
the brief exists. A request becomes a task brief, and each step ends with the
artifact the next role reads. When the request asks for the
change, the same session continues as Builder: read
`roleworks/agents/roles/builder.md` and build. After the Builder's report (and
Gauntlet's test report, when it is staffed), a session that did not write the
change opens as Captain and hands the brief and the reports to Inspector. If your
harness cannot start that session, write the artifacts, name the next role, its
input paths and the acceptance command, and stop: the human starts the session
but does not choose the role. One session never reaches Inspector for the change
it wrote: the review starts fresh. An agent that implements, tests and approves
its own change has skipped the team, and the Inspector's independence is the
reason the team exists.

Each handoff carries an artifact: plan, build report, test report, or review
notes. No verbal handoffs. Say who acted in one line: `[crew] <role> — <what it
does> → <artifact>`, for example `[crew] Builder — src/auth (3 files) → build
exit=0`. That line is narration, not evidence: an exit status in it must come
from a command that ran. The same rows go in the assembly log,
`.crew/tasks/<task>/assembly.md` (`<crew>/agents/prompts/assembly-log.md`), one
row per role. Skills are opt-in, not ambient: load the skill named for the task,
and say which one you used in the final message.

The Inspector's `review.md` comes back to the Captain, who records the outcome as
the closing row of the assembly log: `ACCEPTED`, `CHANGES REQUESTED` (the findings
go back to Builder) or `BLOCKED` (the decision the human owes). A task with no
review, or with changes requested and no next pass, is not done.

## Guardrails (summary)

The registry with enforcement levels is the crew's `roleworks/docs/guardrails.md`.
The config may tighten a limit; loosening one is an explicit, called-out change.
The five human gates and the attempt/turn ceilings are not configurable.

- **Stay in scope.** Change only what the task needs.
- **Stay inside the repository.** No reads or writes outside it unless given an
  exact path.
- **No unrequested expansion.** No new dependencies, services, or infrastructure.
- **No secrets in the repo.** Use `.env` (git-ignored); document keys in
  `.env.example`.
- **No history surgery.** No force-push or commit rewriting without instruction.
- **Never claim a check you did not run.** Report failures and skips plainly.
- **Human gate before irreversible external effects** — deploys, pushes to shared
  branches, publishing, migrations against real data, spend.

## Definition of done

1. The change matches the request — nothing extra was added "while in there".
2. `./scripts/verify.sh` passes, or the failure is reported explicitly.
3. New behavior has a test once a test runner is configured.
4. Guardrails were not weakened silently: a changed guardrail is called out and
   justified in the final message.
5. `docs/` and this file are updated if the layout, commands, roles, or invariants
   changed.
6. The final message states what was checked, what was not, and any assumption made.
7. The task is recorded under `.crew/tasks/<task>/`: `brief.md`,
   `build-report.md` (`test-report.md` when Gauntlet ran), `review.md` by an
   author other than the Builder, and a closing row in `assembly.md`. A change
   with no review is open, not done: report it as open rather than claiming
   completion.
