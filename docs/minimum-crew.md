# Minimum viable crew

A host can adopt Roleworks with three roles and one compact report for small
changes, without giving up the rule that the author never reviews their own
change.

## Start light

```bash
bash roleworks/scripts/hire.sh --crew minimal
```

`--crew minimal` writes `roles=captain builder inspector` into `roster.conf`
(the human gate is implicit and stays with the human). Gauntlet, Scout, Sentinel,
Scribe and Dispatcher are left off. The default installation stays the full
crew; the minimal preset is never the default.

The Inspector floor still holds: `check-crew.sh` fails any roster with `builder`
and no `inspector`, and the Inspector is still never the author of the change it
reviews. The five human gates (deploy, push, release, spend, real-data migration)
are unchanged.

## What it gives up

This preset **lowers assurance**. There is no separate Gauntlet test report, so
`verify.sh` test output is the only test evidence; there is no Sentinel review
for dependency/secret/permission changes and no Scout acceptance pass unless the
host re-enables those roles.

The Builder writes one compact `handoff.md` (template:
[`agents/prompts/handoff.md`](../agents/prompts/handoff.md)) combining build and
test notes. `review.md` stays separate for the Inspector, and the Captain still
writes `report.md` and the closing row in `assembly.md`. `check-closeout.sh`
recognises `handoff.md` as task activity and still requires the review and
closeout report.

## Task size

The Captain records `Size: small` or `Size: standard` in `brief.md`. A `small`
task must stay within `small_diff_limit=` changed lines in `roster.conf`
(default 200, including untracked files and excluding crew infrastructure). The
`size` check in `verify.sh` fails a `small` task over the limit:

```bash
# roster.conf
small_diff_limit=150
```

`Size: standard` is not limited by this check. Teams should not label everything
`small`: the diff limit and the history trailer check are the counterweights.

## Move up to the full crew

Edit `roles=` in `roster.conf` to add the roles you want
(`captain builder gauntlet inspector sentinel scribe scout dispatcher`), keep
`skills.conf` toggled as needed, and run `./scripts/verify.sh`. The host
contract and `.crew/` artifact paths do not change; from then on the Gauntlet
writes `test-report.md` and Sentinel/Scout join when their triggers apply.
