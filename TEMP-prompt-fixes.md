# Roleworks: make a plain prompt run the crew

**Goal:** a person types one request in a hired project and the crew starts, runs, and says who is doing what. No "use the roleworks team" and no answers to "which role are you?".

**Why this order:** items 1–3 make the file say the right thing. Item 4 proves it. Items 5–7 make it visible. The rest keeps the documentation and the version honest.

---

## P0 — A plain prompt starts the crew

- [ ] **1. Add an entry rule to the host scaffold.**
  - **File:** `agents/templates/AGENTS.host.md` (the "Working as a team" section, `:91`).
  - **Change:** replace the sentence "If no role is named, ask which one you are; the Captain is the safe default" with: "A request in this project starts with Captain. Do not ask which role you are. Captain writes the brief, then hands it on."
  - **Why:** this sentence is the reason your prompt stalls. It makes the agent ask a question or stop as Captain. `docs/decisions/0009` says the launcher must state the entry rule, but the shipped file never does.

- [ ] **2. Add a continue rule: one session may carry the work.**
  - **File:** same file, the "Route the work; do not carry it" block (`:100`).
  - **Change:** state that Captain continues as Builder in the same session when the request asks for the change. The agent must announce each role change with the banner from item 5.
  - **Why:** today the file says "write the artifact … and stop: the human starts the next session". That forces 4 prompts for one task. Your test needed 4 role turns that I had to start by hand.

- [ ] **3. Keep Inspector out of that loop, and say so.**
  - **Files:** `agents/templates/AGENTS.host.md`, `agents/roles/captain.md` ("You do not write production code", "Hand off. Do not implement."), `agents/roles/README.md:12` ("Roles are assigned, never assumed").
  - **Change:** allow an agent to act as Captain and then Builder in one session, and never as Inspector on the same change. Inspector stays a fresh, separate session. Update the captain file so it does not contradict the new entry rule.
  - **Why:** items 1–2 change a documented rule. If the old sentences stay, a careful agent obeys the stricter one and stalls again. Leaving the Inspector out keeps the one rule the crew exists for: the reviewer is not the author.

- [ ] **4. Prove the scaffold says it.**
  - **File:** `scripts/selftest.sh` (next to the budget cases at `:838`).
  - **Change:** add cases that read the hired `AGENTS.md` and assert the entry and continue rules are present, and that the "ask which one you are" sentence is gone.
  - **Why:** the crew's own rule is "a check or it is a label" (`docs/architecture.md`). Without a check, the next doc edit can quietly remove the trigger.

- [ ] **Alternative, if you want a switch instead of prose:** add `auto_staff=on` to `roster.conf`. It needs a key, a validator case, `docs/crew-config.md`, a changelog entry and a compatibility note. More work for a weaker result: the default must still be right for every host, so the prose is needed anyway. **Recommendation: prose first.**

---

## P1 — Show the assembly as it happens

- [ ] **5. Define one banner line.**
  - **Files:** `agents/roles/README.md` (staffing section), `agents/templates/AGENTS.host.md` (Working as a team).
  - **Change:** one line at each handoff: `[crew] <role> — <what it does> → <artifact>`, for example `[crew] Builder — my-app/ (34 files) → build exit=0`.
  - **Why:** your note for later. Right now a run gives no signal who acted. A reviewer cannot tell if four agents worked or one did everything.
  - **Rule to state:** the banner is narration, not evidence. The exit status beside it must come from a command that ran.

- [ ] **6. Give the run a log file.**
  - **New file:** `agents/prompts/assembly-log.md`. Written to `.crew/tasks/<task>/assembly.md`.
  - **Change:** one row per role: role, artifact, command, exit status, verdict.
  - **Why:** `.crew/` is already the home for task artifacts (`docs/guardrails.md` §6), and the folder is git-ignored. The log shows the process in the chat and leaves a record the human reads after.

- [ ] **7. Tie the banner to the handoff check.**
  - **Files:** `docs/guardrails.md` §6, `scripts/check-handoff.sh` (optional).
  - **Change:** name the banner in the knowledge rules. If you want it enforced, require the role and exit status in the report's `Commands run` lines — which the check already reads.
  - **Why:** keep the new rule at an honest level. Do not label it Enforced unless a command fails when it is missing.

---

## P2 — Remove the two friction points the test hit

- [ ] **8. Document the nested-package gate gap.**
  - **Files:** `agents/skills/wire-verify.md`, `docs/hiring.md` (§ After the crew is in place).
  - **Change:** say plainly that `verify.sh` discovers tooling at the host root only. A package in a subfolder (`my-app/`) needs `scripts/verify.d/<name>.sh` that runs its build and lint, or the gate proves nothing about it.
  - **Why:** my run passed the gate while the app was never checked. A green run said "crew, docs" and nothing about the app. `REQUIRE_TOOLING=1` would have failed. That is the gap the crew itself calls out, applied to the most common first task.

- [ ] **9. Make the dependency gate usable on a first task.**
  - **File:** `agents/roles/builder.md` ("Gates you may not pass").
  - **Change:** add one clause: "When the owner's request names the stack, that names its scaffold dependencies as approved; record it in the brief. Anything beyond that is a proposal."
  - **Why:** the first real task on a new project always adds dependencies. Without the clause, Builder must stop and ask, or break its own gate. My brief had to reason it out by hand.

---

## P3 — Keep docs, version and checks honest

- [ ] **10. Record the decision.**
  - **Files:** `docs/decisions/0010-entry-rule-and-role-banners.md`, index table in `docs/decisions/0001-record-decisions.md`.
  - **Why:** items 1–3 change who may hold which role in one session. That is a contract change with no cheap reversal. `check-docs.sh` requires the index row.

- [ ] **11. Cut the version.**
  - **File:** `CHANGELOG.md` — `0.11.0`, dated, with **Upgrade notes**.
  - **Why:** each entry tells a host what to do when it moves the pin. Here the host must rewrite its `AGENTS.md` (the crew cannot edit it), so say so, with the exact paragraphs to replace.

- [ ] **12. Update the measured numbers.**
  - **File:** `docs/context-budget.md`.
  - **Why:** it states the scaffold is 135 lines against a 200 ceiling, and the Captain's set 544 against 800. Items 1–2 add lines. `scripts/selftest.sh:838` checks both ceilings, so a growth over 200 fails the crew's own suite. Keep the prose numbers equal to the measured ones.

- [ ] **13. Check the compatibility promise.**
  - **File:** `docs/compatibility.md` (read, not edited).
  - **Why:** a minor may add optional keys, not change meaning. This change touches prose in a host-owned file, so it is a **Breaking** note under `0.x`, not a silent minor. The changelog must say it.

- [ ] **14. Run the gate on the release commit.**
  - **Command:** `bash scripts/verify.sh; echo exit=$?` then `bash scripts/selftest.sh; echo exit=$?`.
  - **Why:** `docs/releasing.md` makes both a pre-tag gate. Both must exit 0 on the exact commit that gets tagged. Note that `secrets`, `licenses` and `crew` report `skipped` on a clean checkout; that is expected and must be stated in the release notes.
