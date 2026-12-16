<!-- crew-skill
owner: sentinel
stacks: any
-->

# Assess supply-chain security

Scope: assess dependency provenance, lockfiles, build integrity and SBOM
expectations. Not in scope: installing new tools or publishing an artifact.
Owner role: Sentinel.

## Inputs

- The change and the dependency/lockfile diff.
- The package registry and install process, CI build steps, and release
  artifacts.
- The dependency policy in `docs/decisions/0003` and the license gate
  (`./scripts/check-licenses.sh`).

## Steps

1. Check the lockfile: committed, matches the manifest, no unlocked floating
   ranges for runtime dependencies, no unexpected source pointing at a fork,
   tarball or git URL.

2. Check install behavior: lifecycle scripts (`postinstall` etc.) that run code
   at install time, private registry or credential use, integrity hashes.

3. Check provenance and maintenance for each new dependency: publisher,
   release history, typosquat risk, and whether the version is pinned to an
   immutable reference.

4. Check build integrity and SBOM: what artifacts are produced, whether the
   build is reproducible from the lockfile, and whether an SBOM or dependency
   inventory is expected and current.

5. Run the license gate and record findings with severity and blocker status:

   ```bash
   ./scripts/check-licenses.sh; echo "exit=$?"
   ```

## Done when

- Lockfile, install-script, provenance and build-integrity checks each have a
  finding or an explicit no-change note.
- Any floating dependency, unreviewed install script or unprovenanced source is
  flagged with a recommendation.
- The license gate result is quoted.
