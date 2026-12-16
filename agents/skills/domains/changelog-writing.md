<!-- crew-skill
owner: scribe
stacks: any
-->

# Write host-facing changelog notes

Scope: write release notes that say what the reader must do, not what changed
internally. Not in scope: tagging or publishing the release (Dispatcher and the
human gate do that).
Owner role: Scribe.

## Inputs

- The last released tag and the commits since it:
  `git log --oneline <last-tag>..HEAD`.
- The host-owned files and interfaces the release changes.
- The changelog file (`CHANGELOG.md`) and its existing headings.

## Steps

1. Read every change and ask: what must a host do when it moves the pin? Notes
   that cannot answer that belong in a commit message or a developer doc, not
   here.

2. Group under the changelog's existing headings (Added, Changed, Fixed,
   Deprecated, Removed, Security, Breaking). Mark any change to a host-owned
   file or config interface **Breaking** and give the exact edit under **Upgrade
   notes**.

3. Quote exact paths, keys and commands; do not name a released version in a
   live page — use the tag-as-version wording the changelog already uses.

4. Do not edit history entries for already released versions unless correcting
   a documented mistake, and say so.

5. Check the links and docs invariants:

   ```bash
   ./scripts/verify.sh --only docs; echo "exit=$?"
   ```

## Done when

- Every entry states a host action or why no action is needed.
- Every breaking change has an upgrade step naming the exact edit or command.
- `./scripts/verify.sh --only docs` exits `0`.
