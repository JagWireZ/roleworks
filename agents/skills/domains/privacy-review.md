<!-- crew-skill
owner: inspector
stacks: any
-->

# Review a change for privacy

Scope: check data minimization, retention and consent against the change. Not
in scope: deciding the organization's lawful basis; report what the code
actually collects and keeps.
Owner role: Inspector.

## Inputs

- The diff and the personal data elements it touches.
- The project's data policy, consent records or retention docs, if any.
- The data-flow review when one exists.

## Steps

1. List each personal data element collected, derived, stored, logged or sent
   to a third party by the change.

2. For each, ask three questions:

   - **Minimization:** is this field necessary for the stated purpose? Would a
     less identifying field or shorter retention do?
   - **Retention:** where is the duration recorded, and is there a working
     deletion/expiry path?
   - **Consent / purpose:** if consent is the basis, is it recorded and is the
     use within what was consented to?

3. Check third-party and cross-border sends: what leaves, to whom, under what
   processor agreement or transfer mechanism.

4. Flag gaps as `blocking:` or `non-blocking:` with `file:line` in `review.md`,
   and name the human decision where policy is missing.

## Done when

- Every personal data element has a minimization, retention and purpose/consent
  verdict.
- Each gap names `file:line` and whether it blocks the change.
- `./scripts/verify.sh` exits `0` and the review verdict is explicit.
