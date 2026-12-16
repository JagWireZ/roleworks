<!-- crew-skill
owner: dispatcher
stacks: any
-->

# Bump a version

Scope: bump SemVer, changelog and tag expectations without pushing or
publishing. Not in scope: creating or moving a tag, pushing, or publishing.
Owner role: Dispatcher.

## Inputs

- The current version and latest tag: `git describe --tags --abbrev=0` and the
  version manifest(s).
- The compatibility policy (`docs/compatibility.md`) and the change list since
  the last tag.
- Every file that records the version (manifest, lockfile, docs).

## Steps

1. Choose the bump from the compatibility policy: breaking contract change →
   major (or the 0.x equivalent the policy defines), new capability → minor,
   fixes only → patch. State the reason in one line.

2. Update every version-bearing file and the changelog entry together; do not
   leave one manifest on the old version:

   ```bash
   grep -rn '<old-version>' --exclude-dir=.git . | head
   ```

3. Confirm the tag name follows the project's convention and record the tag
   command for the human gate, without running it:

   ```bash
   # Run only after human approval:
   git tag -a v<version> -m "v<version>"
   ```

4. Run the gate on the bumped tree:

   ```bash
   ./scripts/verify.sh; echo "exit=$?"
   ```

## Done when

- All version-bearing files and the changelog agree, with the bump reason
  recorded.
- The intended tag command is documented for the human gate.
- No tag, push or publish ran and `./scripts/verify.sh` exits `0`.
