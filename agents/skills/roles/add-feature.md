<!-- crew-skill
owner: builder
stacks: any
-->

# Add a scoped feature

Scope: take one feature request from an approved path set to a passing check,
test first. Not in scope: fixing unrelated defects found on the way (report them;
`fix-bug` has them), adding a dependency (owner's call, `docs/decisions/0003`), or
tidying code the feature did not touch.
Owner role: Builder.

## Inputs

- The feature in one sentence, as the brief states it.
- The declared path set, approved by the human before any edit
  (`docs/guardrails.md` §1), for example `src/ tests/`.
- A project where `REQUIRE_TOOLING=1 ./scripts/verify.sh` already exits `0`; a
  feature cannot be checked in a project whose gate is red for other reasons.

## Steps

1. State the path set in writing before touching code. A file outside it is
   scope creep even when the change is an improvement — improvement is a separate
   request.

2. Write the test first, mirroring the source path (`src/a/b.ts` is tested by
   `tests/a/b.test.ts`, `docs/conventions.md`), asserting the behavior the
   request describes. Run it:

   ```bash
   ./scripts/verify.sh --only test; echo "exit=$?"
   ```

   It must fail — on a missing module or a failed assertion. A test that passes
   here covers behavior that already exists; that is `add-test`, not this skill.

3. Implement inside the declared paths only, until the new test passes. Do not
   touch the test to make it pass.

4. Run the gate with the scope check armed:

   ```bash
   SCOPE_PATHS="src/ tests/" ./scripts/verify.sh; echo "exit=$?"
   ```

5. Prove the scope check is actually armed, once per task, then undo it:

   ```bash
   echo >> docs/architecture.md
   SCOPE_PATHS="src/ tests/" ./scripts/verify.sh; echo "exit=$?"   # 1, names the file
   git checkout -- docs/architecture.md
   ```

6. Commit one line, no authorship (`docs/conventions.md`).

## Done when

- The test failed before the implementation and passed after it — both quoted.
- `SCOPE_PATHS="src/ tests/" ./scripts/verify.sh` exits `0` on the final state.
- The deliberate edit outside the path set exited `1` and named that file.
- `./scripts/verify.sh` exits `0` and `git status --porcelain` is clean.
