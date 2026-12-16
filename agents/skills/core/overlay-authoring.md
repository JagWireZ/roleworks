<!-- crew-skill
owner: any
stacks: any
-->

# Author a project overlay

Scope: add a project-specific role or skill in `crew-local/` without editing the
vendor crew folder. Not in scope: upstream skills that belong to every host, or
editing `roleworks/` directly.
Owner role: any.

## Inputs

- The crew folder (`crew_dir`, default `roleworks/`) and the overlay path
  (`overlay_dir`, default `crew-local/`).
- The crew-relative path the file would have: `agents/roles/<role>.md` or
  `agents/skills/<tier>/<skill>.md`.
- `roster.conf` and `skills.conf` at the host root.

## Steps

1. Mirror the crew path under the overlay. For a skill, keep the tier directory:

   ```bash
   mkdir -p crew-local/agents/skills/domains
   ```

2. Copy the shape of the crew file you are overriding and keep its
   `crew-skill` header, with `owner:` naming a role the project staffs or
   `any`.

3. Enable it in the host config:

   - a new role: add its call sign to `roles=` in `roster.conf`;
   - a new skill: add `<name>=on` to `skills.conf`;
   - an override: the overlay wins by path, no extra key is needed.

4. Validate the config and prove the vendor folder stayed clean:

   ```bash
   ./scripts/verify.sh --only crew; echo "exit=$?"
   git -C roleworks status --porcelain
   ```

## Done when

- The overlay file resolves ahead of the crew file in `check-crew.sh`.
- `./scripts/verify.sh --only crew` exits `0`.
- `git -C <crew_dir> status --porcelain` prints nothing.
- The project-specific content is absent from the crew folder.
