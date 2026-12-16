<!-- crew-skill
owner: dispatcher
stacks: any
-->

# Assemble release notes

Scope: assemble user-facing release notes from verified changes only. Not in
scope: claiming tests passed that did not run, or tagging/publishing the release.
Owner role: Dispatcher.

## Inputs

- The last released tag and the changes since:
  `git log --oneline <last-tag>..HEAD`.
- The verified reports: `test-report.md`, `review.md`, `build-report.md`.
- The changelog/release-notes convention and the existing entries.

## Steps

1. List the user-visible changes from the commits and reports. Drop internal
   refactors unless they change a user or host action.

2. Quote only verification from commands run on the final state; copy the
   command and exit status from the report, and rerun the gate yourself to
   confirm:

   ```bash
   ./scripts/verify.sh; echo "exit=$?"
   ```

3. Write each section as what a reader must do or notice, not an internal
   changelog of files. Mark breaking changes and include upgrade steps.

4. Include the rollback line and an approval placeholder that is empty until a
   human approves. Name anything skipped or not run.

5. Check the notes against the run mechanically:

   ```bash
   grep -nE 'exit=[0-9]+|passed [0-9]+, skipped [0-9]+, failed [0-9]+' <notes path>
   ```

## Done when

- Every claim in the notes comes from a verified report or a command run in this
  task, quoted.
- Breaking changes have upgrade instructions; rollback and approval slots
  exist.
- No unverified claim is written as fact and `./scripts/verify.sh` exits `0`.
