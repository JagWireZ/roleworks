<!-- crew-skill
owner: inspector
stacks: any
-->

# Review a diff

Scope: one cold read of a change before it merges, ending in approve or request
changes. Not in scope: rewriting the change (the author owns the fix), approval
with a blocking finding open, or reviewing your own work — the Inspector is never
the author of the diff (`CREW.md`, `docs/conventions.md`).
Owner role: Inspector.

## Inputs

- The diff, and the task's declared path set and acceptance command.
- The check it claims to satisfy. Run it yourself; do not accept a report of it.

## Steps

1. Cold read the diff **before** its description:

   ```bash
   git diff <base>...<head>
   ```

   Write down what it does in one sentence. Read the PR text afterwards and notice
   where the two disagree — the gap is where defects live.

2. Run the acceptance command yourself. A diff whose own test fails is blocked
   regardless of how well it reads, and a green suite you ran is worth more than a
   green suite you were told about.

3. Read for these, in this order:

   - a behavior change with no test that pins it;
   - an error swallowed rather than handled (`catch {}`, a fallback that hides a
     failure, a retry that cannot fail);
   - scope creep: files outside the declared paths;
   - real data, credentials or tokens in fixtures, logs or messages;
   - a check weakened to pass: skipped test, loosened assertion, `--force`.

4. Label every finding, and give each one a location and a reason:

   ```
   blocking: src/parse-count.ts:7 — catch returns 0 for every failure, so a
   malformed count is indistinguishable from a real zero. Test covers only "42".
   ```

   `non-blocking:` for style, naming, and notes — say plainly that it can ship
   without them.

5. Decide in one line: **approve** (no blocking findings) or **request changes**
   (any blocking finding). Silence is not approval, and "looks fine" is not a
   review.

## Done when

- Every finding is labeled `blocking:` or `non-blocking:` and names `file:line`.
- A diff with a planted defect draws a `blocking:` finding naming that file and
  line, and is not approved.
- The same diff with the defect removed draws no blocking findings.
- The review is written as a handoff artifact, not spoken
  (`docs/guardrails.md` §6).
