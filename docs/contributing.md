# Reporting a crew bug, and contributing back

A patch to `roleworks/` does not survive: it is vendor content, and moving the
pin replaces tracked files. There are three ways to change crew behavior, and they
differ by who the change is for.

## 1. One project needs different behavior: use the overlay

Put the replacement in `crew-local/` at the crew's relative path, name a role in
`roster.conf` and toggle a skill in `skills.conf`:

```
my-project/
├── roster.conf                                  # roles=… security
├── skills.conf                                  # handoff=on, hipaa-review=on
└── crew-local/
    └── agents/
        ├── roles/security.md
        └── skills/hipaa-review.md
```

- A role or skill present in both trees resolves to the overlay.
- An overlay skill keeps the header its catalog requires
  ([`crew-config.md`](./crew-config.md) § Skill headers); the `crew` check
  validates it exactly like a crew file.
- `crew-local/` never has to exist, and nothing is auto-loaded from it: the config
  names what is staffed.

A skill that proves useful to more than one host belongs upstream, not in the
overlay.

## 2. The crew is wrong: report it

A bug is behavior that is wrong for every host: a check that cannot see a
toolchain it claims to support, a role whose instructions send an agent to the
wrong file, an installer that overwrites a file, a policy that contradicts
another policy.

Report it with:

- the pinned version — the output of `git -C roleworks describe --tags`,
- the exact command you ran and its full output,
- the smallest reproduction you can build, and what you expected instead,
- what you did as a workaround, if anything.

No secrets, host data or real customer names. A minimal synthetic repro is enough.

Until it is fixed, the overlay is the supported workaround. Do not carry a patch
to the crew folder: the next pin move silently reverts it.

## 3. The change is useful to every host: contribute it upstream

1. Fork the crew repository, or work in a checkout of it.
2. Make the change on `agent/<role>/<task>`, never on the default branch
   ([`conventions.md`](./conventions.md)).
3. Run `./scripts/verify.sh`. A change to a check needs a case in
   `scripts/selftest.sh` that fails without the change; a change to a rule needs
   its enforcement level updated in [`guardrails.md`](./guardrails.md).
4. Add or update the decision record when the change is expensive to reverse
   ([`decisions/0001`](./decisions/0001-record-decisions.md)), and index it.
5. Open a pull request with one line of intent, the commands you ran, and their
   exit statuses. One logical change per pull request.

The project's own contract — commit style, scope, human gates — is
[`CREW.md`](../CREW.md). Contributing needs no host project: the crew's checks
never read a host.

## What a host should not do

- Depend on an edit inside `roleworks/`, including `docs/template-history/`.
- Point the pin at a fork and call it an upgrade without recording why.
- Patch a check locally instead of reporting it.
