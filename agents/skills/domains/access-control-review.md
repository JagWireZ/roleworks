<!-- crew-skill
owner: sentinel
stacks: any
-->

# Review access control

Scope: review authentication, authorization, least privilege and tenant
isolation. Not in scope: changing identity provider settings or issuing
credentials.
Owner role: Sentinel.

## Inputs

- The change and every route, handler, job, CLI command or data query it adds
  or changes.
- The authentication mechanism and how identity reaches the code.
- The authorization model: roles, permissions, tenants, resource ownership.

## Steps

1. Map each actor, action and resource the change exposes or touches.

2. Check authentication on every entry point: is identity required and
   verified, or is any path anonymous by mistake?

3. Check authorization per action/resource: is the check on the server, at the
   resource, default-deny, and enforced for both read and write paths? Look for
   missing checks, client-supplied role/tenant ids, and IDOR patterns.

4. Check least privilege: service accounts and tokens scoped to the minimum
   action/resource, no broad admin key used for a read, no long-lived shared
   credential added.

5. Check tenant isolation: every query and cache key scoped by tenant, no
   cross-tenant fallback, and no leaking existence through error messages.

6. Write the matrix and findings with `file:line`, severity and blocker status:

   | Actor | Action | Resource | AuthN | AuthZ / tenant | Result |
   | --- | --- | --- | --- | --- | --- |

## Done when

- Every new/changed entry point has an authentication and authorization verdict.
- Missing checks, client-trusted identity and cross-tenant paths are flagged as
  blockers where applicable.
- Findings name `file:line` and a concrete fix.
