<!-- crew-skill
owner: builder
stacks: any
-->

# Implement against WCAG 2.2 AA

Scope: implement UI changes so they meet the WCAG 2.2 AA criteria the change
touches, keyboard and assistive-tech first. Not in scope: claiming visual or
screen-reader verification you did not perform.
Owner role: Builder.

## Inputs

- The UI change and the affected user flows.
- The WCAG 2.2 AA success criteria relevant to those flows (contrast, names,
  keyboard, focus order, reflow, target size, motion, status messages).
- Any existing automated accessibility check in the project.

## Steps

1. List the criteria the change touches and what each requires in the markup.

2. Implement with semantic HTML first, visible labels and names for controls,
   keyboard reachability and a visible focus state. Add ARIA only where native
   semantics cannot express the widget.

3. Check keyboard behavior and focus order manually; if an automated check
   exists, run it:

   ```bash
   ./scripts/verify.sh --only test; echo "exit=$?"
   ```

4. For any check not performed (screen reader, visual contrast on a real
   screen, reduced-motion), state it as not checked in `build-report.md` — an
   unviewed UI is unverified (`docs/guardrails.md` §4).

5. Run the gate:

   ```bash
   ./scripts/verify.sh; echo "exit=$?"
   ```

## Done when

- Each touched criterion is listed as pass or not tested, with the reason.
- Keyboard reachability and accessible names were checked or explicitly marked
  unverified.
- `./scripts/verify.sh` exits `0`.
