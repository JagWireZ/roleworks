<!-- crew-skill
owner: sentinel
stacks: any
-->

# Audit secrets management

Scope: audit credential storage, access, rotation and leakage paths. Not in
scope: rotating credentials yourself or installing a secret manager.
Owner role: Sentinel.

## Inputs

- The change and the credentials it reads, writes or adds: API keys, tokens,
  passwords, signing keys, certificates.
- The secret storage: env files, secret manager, CI variables, committed files.
- The secret scanner (`./scripts/verify.sh --only secrets`).

## Steps

1. Inventory each credential: name, where it is stored, who/what can read it,
   and how it is injected at runtime.

2. Check leakage paths: committed files and history, logs and error messages,
   fixtures, build artifacts, CI output, URLs and query strings.

3. Check rotation: owner, rotation procedure, expiry, revocation path, and
   whether the same secret is shared across environments.

4. Run the scanner and quote it:

   ```bash
   ./scripts/verify.sh --only secrets; echo "exit=$?"
   ```

5. For any suspected committed secret, call it rotated-not-deleted: report it as
   a blocker and let the human rotate it. Never echo the secret value.

## Done when

- Every credential has storage, access, rotation and leakage verdicts.
- Any committed or logged secret is marked blocker and rotate, without echoing
  its value.
- The scanner status is quoted as run, skipped or unavailable.
