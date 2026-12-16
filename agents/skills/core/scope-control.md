<!-- crew-skill
owner: captain
stacks: any
-->

# Control task scope

Scope: detect and cut scope creep before the build starts, and keep the declared
path set honest. Not in scope: rejecting a legitimate request; that is a new
task with its own brief.
Owner role: Captain.

## Inputs

- The human's request and the draft brief.
- The project layout and the files the work is likely to touch.

## Steps

1. List every requested change in one column and every adjacent improvement the
   request does not ask for in another.

2. Put the adjacent improvements under **Out of scope** in the brief, naming the
   real defect or cleanup so it is reported, not silently done.

3. Turn the in-scope items into the declared path set. A path outside it is
   scope creep even when it is an improvement.

4. Check the slices against the path set — a slice that needs a file outside it
   either widens the set now or leaves the scope:

   ```bash
   grep -n 'Out of scope' .crew/tasks/<task>/brief.md
   ```

5. After the build, verify the path set was respected:

   ```bash
   SCOPE_PATHS="src/ tests/" ./scripts/verify.sh; echo "exit=$?"
   ```

## Done when

- The brief has an explicit **Out of scope** section with at least one named
  adjacent change.
- Every declared path is needed by at least one slice.
- `SCOPE_PATHS="<declared paths>" ./scripts/verify.sh` exits `0` on the final
  state, or the failure names the file outside the set.
