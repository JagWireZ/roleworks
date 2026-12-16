<!-- crew-skill
owner: builder
stacks: any
-->

# Wire a toolchain into verify.sh

Scope: make `scripts/verify.sh` actually check the project by giving it real
`lint` / `typecheck` / `test` commands, so strict mode can pass. Not in scope:
adding dependencies the stack does not need, choosing the stack
(`choose-stack` does that), or editing `verify.sh`'s discovery logic — if the
discovery cannot see your toolchain, that is a crew bug. Report it
([`../../../docs/contributing.md`](../../../docs/contributing.md)); a host must not
patch it in place, because the fix is lost on the next pin move.
Owner role: Builder.

Every path below is the host's. `./scripts/verify.sh` is the host wrapper, which
runs the crew's checks against this project.

## Inputs

- A project whose stack is recorded (`docs/decisions/NNNN-stack.md`) and whose
  `REQUIRE_TOOLING=1 ./scripts/verify.sh` still exits `1`.
- `scripts/verify.sh`, which discovers `package.json` scripts named `lint`,
  `typecheck` and `test` for Node projects.
- Dependencies pre-approved by the stack decision. For the Node default in
  `docs/decisions/0005` that is TypeScript, Vitest and `license-checker`;
  anything else is a new dependency and needs the owner's approval first
  (`docs/decisions/0003`). The Node command set is
  [`stacks/node.md`](../stacks/node.md).

## Steps

1. Record the starting point: `REQUIRE_TOOLING=1 ./scripts/verify.sh; echo
   "exit=$?"` → `1`. This is the number the skill has to change.

2. Install the approved dev dependencies and commit the lockfile:

   ```bash
   npm install --save-dev typescript vitest @types/node license-checker
   ```

3. Name the commands `verify.sh` already looks for, so no discovery code is
   touched:

   ```bash
   npm pkg set type=module
   npm pkg set scripts.typecheck="tsc --noEmit"
   npm pkg set scripts.test="vitest run"
   ```

   Add `scripts.lint` only when a linter is worth its config file; `verify.sh`
   runs whatever exists and skips what does not, and a linter with no rules is a
   check in name only.

4. Add `tsconfig.json` with `"strict": true` and `"noEmit": true`, and one real
   source file with one real test — a suite that runs zero tests proves nothing.
   Follow the path mirror: `src/<name>.ts` is tested by `tests/<name>.test.ts`
   (`docs/conventions.md`).

5. Run the check that matters: `REQUIRE_TOOLING=1 ./scripts/verify.sh; echo
   "exit=$?"`. It must print each discovered step and end `All N check(s)
   passed.`

6. Prove the wire is live, do not assume it: break the test on purpose (flip an
   expectation), run both commands, and confirm both now exit `1`. Restore it and
   confirm `0` again. Then commit.

## A package in a subfolder

`verify.sh` discovers tooling at the host root only: `package.json`,
`pyproject.toml` or `setup.cfg`, `Cargo.toml`, and a `Makefile` with a `check:`
target. It never walks into subdirectories. An app in `my-app/` is therefore
invisible to it: the gate goes green, proves the crew's own checks, and says
nothing about the app.

`REQUIRE_TOOLING=1` does not close this gap. It fails when no project check ran
at all — root tooling that exists and passes hides the nested package instead of
exposing it.

Register the package as its own check, and leave the wrapper alone:

```bash
# scripts/verify.d/my-app.sh — exit 0 ok, 3 skipped, anything else failed
set -euo pipefail
command -v npm >/dev/null || exit 3   # absent tool is a skip, not a failure
cd "$PROJECT_ROOT/my-app"
npm ci --silent
npm run lint
npm run build
npm test
```

The wrapper exports `PROJECT_ROOT`, runs `scripts/verify.d/*.sh` in name order,
labels each one `verify.d/<name>`, and keeps going after a failure. Exit `3` only
when the tool the script needs is genuinely absent — a skip appears under `NOT
PROVEN:`, which is honest, while exit `0` from a script that never ran the build
is not.

## Done when

- `./scripts/verify.sh` exits `0` and prints at least `typecheck` and `test`.
- Every package in a subfolder has its own `scripts/verify.d/<name>.sh`, and
  breaking its build makes the gate fail.
- `REQUIRE_TOOLING=1 ./scripts/verify.sh` exits `0` — the whole point of the
  skill.
- With one deliberately broken test, both commands exit `1`.
- A broken nested package fails the run through its `verify.d` check, not
  silently passes.
- `git status --porcelain` is clean and the lockfile is committed.
