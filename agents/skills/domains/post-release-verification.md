<!-- crew-skill
owner: dispatcher
stacks: any
-->

# Verify a post-release artifact

Scope: verify the released artifact is reachable and matches the changelog. Not
in scope: republishing, moving a tag, or deploying a fix.
Owner role: Dispatcher.

## Inputs

- The exact released version, tag, artifact/digest and intended URL or registry.
- The changelog entry for that version.
- Approval for any network access beyond local checks, as the guardrails
  require.

## Steps

1. Record the release identity: version, tag, commit sha, artifact name and
   checksum if available.

2. Check reachability through the lowest-risk read only: local tag/ref, package
   registry metadata, or the published URL HEAD request when network access is
   approved. Quote the command and exit status:

   ```bash
   git tag --list 'v<version>'
   <reachability command>; echo "exit=$?"
   ```

3. Compare the reachable version, commit and artifact metadata with the
   changelog entry and version manifest. A mismatch is a finding, not a rounding
   error.

4. Run the minimal post-release smoke check from the docs if one exists, and
   record what was not checked.

5. Report either `reachable and matching` or the discrepancy; if reachability
   could not be confirmed, report `unreachable` / `not confirmed` — never
   `released`.

## Done when

- Reachability, version and changelog match are each backed by a quoted command
  and exit status, or marked not checked with the reason.
- Any discrepancy is reported with what was observed.
- No tag was moved, nothing was published, and no fix was deployed.
