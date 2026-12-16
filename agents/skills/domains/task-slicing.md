<!-- crew-skill
owner: captain
stacks: any
-->

# Slice a task

Scope: turn a large request into independently verifiable slices with explicit
owners and gates. Not in scope: writing the implementation, or slicing so small
that each change has no observable outcome.
Owner role: Captain.

## Inputs

- The request and the draft brief at `.crew/tasks/<task>/brief.md`.
- The enabled roles from `roster.conf`, and the declared path set.

## Steps

1. Break the request into vertical slices that each produce an observable
   result. A slice that only refactors scaffolding is folded into the slice that
   uses it.

2. Give every slice an owner role from the enabled roster, the files it touches
   (inside the declared path set), and one acceptance command with its expected
   exit status.

3. Order slices so each one leaves the tree green. Do not place a slice that
   requires another slice's unmerged change before it.

4. Make each acceptance command able to fail: state what it proves and what
   failure would look like.

5. Record the slices under `## Slices` in the brief:

   ```bash
   grep -c '^### Slice' .crew/tasks/<task>/brief.md
   ```

## Done when

- Every slice has an owner role, a file list inside the declared paths, and a
  copy-pasteable acceptance command with an expected exit status.
- `grep -c '^### Slice' .crew/tasks/<task>/brief.md` prints at least `1`.
- No slice depends on an undeclared file, role or external action.
