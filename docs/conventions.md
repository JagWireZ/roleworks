# Conventions

The crew's conventions. A host keeps its own style guide for its product; the
rules below that mention `src/`, `tests/` or CI describe what a host's
contributors do, and the crew enforces none of them. The crew itself is
stack-free, so no language-specific style guide lives here.

## Code

- Small, focused modules. One reason to change per file.
- Explicit names over abbreviations; no single-letter identifiers outside loop
  indices.
- No commented-out code. Git remembers.
- Errors are handled where they can be acted on, not swallowed.

## Files and naming

- `kebab-case` for filenames, directories and scripts.
- In a host project, tests mirror source paths: `src/foo/bar.ts` →
  `tests/foo/bar.test.ts`.
- Agent assets: `agents/skills/<tier>/<verb-noun>.md` (tiers `core/`, `roles/`, `domains/`), `agents/prompts/<task>.md`,
  `agents/workflows/<process>.md`, `agents/roles/<role>.md`.
- Docs are lowercase except `AGENTS.md`, `CREW.md` and `README.md`.

## Writing docs and skills

- Write for a reader with no chat history and no memory of yesterday.
- Update the file that is wrong instead of adding a second file that is also right.
- One idea per heading; if a doc needs a table of contents, split it.
- Skills state their check. A skill without a verifiable last step is a note, and
  notes belong in `docs/`.

## Branches and worktrees

- Agent work happens on `agent/<role>/<task>`, never directly on the default
  branch.
- One worktree per concurrent agent: `git worktree add ../<task> -b
  agent/<role>/<task>`. Two agents in one worktree overwrite each other's
  uncommitted work.
- The diff-scope base is the merge base with `origin/master`. With no upstream,
  pass the baseline from the task brief: `SCOPE_BASE=<sha> ./scripts/verify.sh`.

## Commits

**One line, no authorship.** A commit message is a single Conventional Commits
subject and nothing else:

```
feat: add request validation for the upload endpoint
fix: retry transient storage errors
docs: record the decision to use SQLite
```

- No body. Rationale lives in the diff, the docs it changes, or the PR text.
- No footers or attribution: no `Co-Authored-By`, no "Generated with", no
  `Signed-off-by`, no trailers of any kind.
- Imperative mood, no trailing period, one logical change per commit.
- If the change touches a guardrail, name it in the PR text, not the message.

## Platforms and integrations

- Do not commit provider-specific config (CI, hosting, issue templates, deploy
  targets) to the crew. Describe the contract in `docs/`, write the adapter in the
  host.
- The only integration contract today is [`ci-contract.md`](./ci-contract.md).
- If an adapter needs a decision record, `docs/decisions/` is where it goes.

## Testing

- Every bug fix gets a regression test once a runner exists.
- Tests are deterministic: no network, no wall-clock sleeps, no shared state.
- A test that cannot fail is deleted.
- Report the command and its exit status, not just "tests pass".

## Review

- Read the diff without the description first; if the description is needed to
  understand it, the diff is wrong.
- Label blocking vs. non-blocking comments.
- Unrelated cleanup is a separate change.
