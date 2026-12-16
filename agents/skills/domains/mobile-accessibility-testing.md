<!-- crew-skill
owner: scout
stacks: any
-->

# Run a first-use mobile accessibility pass

Scope: run a first-use accessibility pass with keyboard/switch access and a
screen reader on mobile. Not in scope: a full WCAG audit or fixing the UI.
Owner role: Scout.

## Inputs

- The mobile app/build under test and its first-use flow.
- The available device/OS and screen reader: TalkBack on Android, VoiceOver on
  iOS.
- A keyboard or switch-access setup if the flow targets it.

## Steps

1. Record the exact build, device, OS version and screen reader version. Start
   from a fresh install or cleared app state.

2. With the screen reader on, complete the first-use flow. Record where focus
   goes, whether each control announces a name/role/state, and any trap or
   unlabeled control.

3. With keyboard/switch access if applicable, traverse the flow and check focus
   order, activation, and that focus is not hidden behind overlays.

4. Check touch targets, zoom/resize/reflow, motion and color-only cues against
   WCAG 2.2 AA expectations for the touched screens.

5. Write each finding with the screen, expected vs actual, severity, and
   docs/product/both classification; list every combination not tested.

## Done when

- Tested build/device/OS/screen-reader versions are recorded, and untested
  combinations are named.
- Every finding has expected/actual, severity and owner; the pass/fail verdict
  is in the acceptance report.
- The acceptance report's verdict matches the report template and
  `check-handoff.sh` exits `0`.
