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
- No page names a released tag, so nothing can go stale or point at a tag that
  does not exist yet.

## Tag rules

- Annotated tag on the green commit: `git tag -a <version> -m "<version>"`.
- A tag is never moved and never deleted. Fix mistakes forward, in the next patch.
- `git push origin master` and `git push origin <version>` are the owner's
  actions. Until they run, the tag exists on one machine only.

## Post-tag smoke test

From a fresh clone, in a temporary directory:

```bash
git clone <repo-url> /tmp/roleworks-check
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

## Stale pins

There is no telemetry: the crew cannot learn which tag a host still runs. The
supported version is the latest tag, so a stale pin is learned from a bug report
or a changelog question, and the answer is always the same — move the pin and read
every entry crossed.
