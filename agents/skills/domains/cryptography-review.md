<!-- crew-skill
owner: sentinel
stacks: any
-->

# Review cryptography

Scope: check key management, algorithms, TLS settings and randomness usage. Not
in scope: designing a new cryptographic protocol or changing production keys.
Owner role: Sentinel.

## Inputs

- The change and every crypto call it adds or changes: hashing, encryption,
  signing, key derivation, randomness, TLS.
- Key storage, access, rotation and lifetime.
- The project's crypto policy or decision record, if one exists.

## Steps

1. Inventory each cryptographic use: purpose (password, token, encryption,
   integrity, random id), primitive and parameters (key size, mode, hash,
   iteration count).

2. Check algorithms and parameters against current practice: no MD5/SHA-1 for
   security, no ECB, no static/predictable IV or nonce reuse, adequate key
   length, password hashing with a memory-hard KDF and salt.

3. Check key management: keys from a secret manager or KMS, not hard-coded,
   scoped, rotatable, versioned, with a separation between test and production.

4. Check randomness: secrets from a CSPRNG (`crypto.randomBytes`,
   `secrets.token_*`, `/dev/urandom`), never `Math.random`/`random` seeded from
   time.

5. Check TLS and verification: certificate verification on, modern protocol
   versions and cipher suites, no "verify=false" or disabled hostname checks,
   no custom pinning without a rotation plan.

6. Write inventory and findings with `file:line`, severity and blocker status.

## Done when

- Every crypto use has an algorithm/parameter, key-management, TLS and
  randomness verdict.
- Weak primitives, hard-coded keys, non-CSPRNG secrets and disabled verification
  are flagged with a fix.
- No key material appears in the report.
