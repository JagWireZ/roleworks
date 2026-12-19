# Releasing

How a version is prepared, tagged and smoke-tested. What a version may contain:
[`compatibility.md`](./compatibility.md). How a host upgrades:
[`hiring.md`](./hiring.md).

The crew is a static library: a release is a tag on a commit, never a published
artifact. The human owner performs the tag and the push
([`guardrails.md`](./guardrails.md) §2); an agent prepares the commit and never
creates or moves a tag.

## Pre-tag gate

On a clean tree, on the exact commit that will be tagged:

```bash
bash scripts/verify.sh; echo exit=$?
bash scripts/selftest.sh; echo exit=$?
```

Both must exit 0. Then check the release itself:

- `CHANGELOG.md` has a dated entry with **Upgrade notes** naming every host-owned
  file a host must edit. There is no version file to bump: the tag is the only
  place a version is recorded.
- The quickstarts use `git describe --tags`, so they need no edit.
- Run the clean-host install test on Linux, and on Windows through Git Bash or
  WSL, before tagging; record the results with the release.
- Each **Breaking** change since the previous tag has a migration note or an
  explicit warning-release notice.
- The release checklist is complete: changelog entry, compatibility doc, tag
  (signed if a key exists), GitHub Release from the changelog, and the post-tag
  install test from the published tag.

## Tag rules

- Annotated tag on the green commit: `git tag -a <version> -m "<version>"`.
- A tag is never moved and never deleted. Fix mistakes forward, in the next patch.
- `git push origin master` and `git push origin <version>` are the owner's
  actions. Until they run, the tag exists on one machine only.
- Sign future tags when the maintainer has a signing key (`git tag -s <version>
  -m "<version>"`). Never rewrite or re-sign an existing tag; the pre-1.0 tags
  through `v0.11.0` stay as published.

## Publish a GitHub Release

A tag alone is not a GitHub Release. The human owner publishes one from the
matching `CHANGELOG.md` entry; an agent prepares the notes and never creates or
publishes a release ([`guardrails.md`](./guardrails.md) §2).

1. Find the entry: `## [0.11.0]` (and the exact tagged commit) in
   [`CHANGELOG.md`](../CHANGELOG.md).
2. Publish it against the existing tag, never moving or recreating the tag:

   ```bash
   gh release create v0.11.0 --title v0.11.0 --notes-file <notes.md>
   ```

   Copy the relevant section (including **Breaking** and **Upgrade notes**) into
   `<notes.md>`, or use `gh release create <version> --generate-notes` and paste
   the changelog entry over the generated body.
3. For later releases, use the same step with the new `<version>` tag after the
   pre-tag gate and clean-host smoke test pass. GitHub Release notes are taken
   from `CHANGELOG.md`; do not write a second, divergent release note.

Record the release URL in the release commit or handoff so hosts can find it.

## Supply chain: checksums and signature verification

For each tag, publish a checksum with the GitHub Release so a host can verify
the archive it downloads:

```bash
git archive --format=tar --prefix="roleworks-<version>/" <version> \
  | sha256sum > "roleworks-<version>.tar.sha256"
gh release upload <version> "roleworks-<version>.tar.sha256"
```

To verify a tag before checking it out: `git tag -v <version>` (a signed tag
prints the signer; an unsigned tag prints `no signature found`, which is the
pre-1.0 default) and `git rev-parse <version>^{commit}` compared with the checked
commit. Verify a downloaded archive with `sha256sum -c
roleworks-<version>.tar.sha256`. Existing tags are never rewritten to add
signatures.

## Post-tag smoke test

From a fresh clone, in a temporary directory:

```bash
git clone https://github.com/JagWireZ/roleworks.git /tmp/roleworks-check
git -C /tmp/roleworks-check checkout \
  "$(git -C /tmp/roleworks-check describe --tags --abbrev=0)"
mkdir /tmp/check-host && cd /tmp/check-host && git init
cp -R /tmp/roleworks-check roleworks
bash roleworks/scripts/hire.sh
bash scripts/verify.sh; echo exit=$?
```

That is the path a first-time host takes: the tag checks out, hire writes the host
files, and the gate is green on a host with no stack. If it fails, fix forward in
a patch release; do not retag.

## Release checklist

- [ ] `CHANGELOG.md` dated entry with **Breaking** / **Upgrade notes** where
  needed; compatibility doc updated (`docs/compatibility.md`).
- [ ] Pre-tag gate green on the exact commit (`verify.sh`, `selftest.sh`).
- [ ] Clean-host install test on Linux and Windows (Git Bash or WSL).
- [ ] Annotated tag created by the human owner (signed when a key exists); never
  moved or recreated.
- [ ] GitHub Release published from the `CHANGELOG.md` entry against the tag,
  with the tag archive checksum attached.
- [ ] Post-tag smoke test from a fresh clone of the published tag; tag signature
  or checksum verification documented in the release notes.

## Stale pins

There is no telemetry: the crew cannot learn which tag a host still runs. The
supported version is the latest tag, so a stale pin is learned from a bug report
or a changelog question, and the answer is always the same — move the pin and read
every entry crossed.
