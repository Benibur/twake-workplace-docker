---
phase: 04-auth-proxy-layer
plan: 01
subsystem: infra
tags: [traefik, lemonldap, sso, ldap, reverse-proxy, docker, tls]

# Dependency graph
requires:
  - phase: 03-database-layer
    provides: running LDAP container on twake-network for LemonLDAP authentication
  - phase: 02-ssl-network-foundation
    provides: self-signed CA and wildcard TLS cert, twake-network Docker network
provides:
  - Traefik reverse proxy serving all *.twake.local routes over HTTPS
  - LemonLDAP SSO portal at https://auth.twake.local
  - LemonLDAP admin interface at https://manager.twake.local
  - Traefik dashboard at https://traefik.twake.local
  - Verified SSO login with user1/user1 (LDAP authentication chain confirmed)
  - README Step 2 with correct wrapper.sh command and port conflict documentation
affects:
  - 05-communication-layer
  - 06-document-layer
  - 07-consolidation

# Tech tracking
tech-stack:
  added: [traefik v2, lemonldap-ng, docker-socket-proxy]
  patterns:
    - wrapper.sh orchestration pattern (same as Phase 3)
    - Traefik Docker provider label-based routing
    - LemonLDAP SSO with LDAP backend

key-files:
  created: []
  modified:
    - twake_db/ldap/bootstrap/users.ldif
    - README.md

key-decisions:
  - "Port 80 conflict resolved by stopping conflicting service (Option A preferred over port remapping Option B)"
  - "README /etc/hosts block must have user1-home.twake.local, user2-home.twake.local, user3-home.twake.local entries — absent entries cause confusion at login redirect"
  - "README Step 2 warns that login redirect to user1-home.twake.local (Cozy Stack) is expected — that service starts in a later phase"
  - "CA trust must be completed before testing HTTPS URLs — README Step 2 reminds of this dependency"
  - "README /etc/hosts block formatting must avoid line-break-prone multi-line presentation to prevent copy-paste errors"

patterns-established:
  - "Pattern: wrapper.sh up -d <service_group> is the canonical start command for all service groups"
  - "Pattern: README steps remind user of prerequisite steps (CA trust) before browser verification"

requirements-completed: [DEPLOY-02]

# Metrics
duration: ~407min
completed: 2026-03-22
---

# Phase 4 Plan 01: Auth Proxy Layer Summary

**Traefik + LemonLDAP SSO deployed with LDAP auth verified: all 3 HTTPS URLs accessible and user1/user1 login confirmed working**

## Performance

- **Duration:** ~407 min (including human-in-the-loop browser verification checkpoint)
- **Started:** 2026-03-22T15:33:41Z
- **Completed:** 2026-03-22T22:00:00Z
- **Tasks:** 3 (including 1 human-verify checkpoint)
- **Files modified:** 2

## Accomplishments

- All 3 twake_auth containers (lemonldap-ng, reverse-proxy, docker-socket) running healthy
- HTTPS routing via Traefik confirmed for auth.twake.local, manager.twake.local, and traefik.twake.local
- SSO login with user1/user1 on auth.twake.local succeeds — confirms the full chain: Traefik routing -> LemonLDAP SSO -> LDAP authentication
- README Step 2 corrected from wrong `cd twake_auth && ./compose-wrapper.sh up -d` to `./wrapper.sh up -d twake_auth`, with port conflict documentation (Options A and B equal weight), 3 verification URLs, login test, and wait time

## Task Commits

Each task was committed atomically:

1. **Task 1: Resolve port 80 conflict, fix Traefik labels, deploy twake_auth** - `f18e28a` (fix)
2. **Task 2: Update README Step 2 with correct command and port conflict documentation** - `f91fbd6` (docs)
3. **Task 3: Verify auth layer in browser** - human-verify checkpoint, approved by user

## Files Created/Modified

- `twake_db/ldap/bootstrap/users.ldif` - Populated from template with correct LDAP base DNs (required for user1/user1 login to work)
- `README.md` - Step 2 updated with correct wrapper.sh command, port conflict options, wait time, verification URLs (3), login test, and CA trust reminder

## Decisions Made

- Port 80 conflict resolved via Option A (stopping conflicting service) — port remapping (Option B) was documented but not needed
- README /etc/hosts block must include user1-home, user2-home, user3-home entries — these were absent during verification and caused confusion when login redirected to user1-home.twake.local
- README Step 2 should warn that post-login redirect to user1-home.twake.local is expected behavior (Cozy Stack not yet started)
- CA trust reminder added to Step 2 — browser HTTPS test cannot proceed without it

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 2 - Missing Critical] users.ldif populated with correct LDAP base DNs**
- **Found during:** Task 1 (deploy twake_auth)
- **Issue:** users.ldif contained template placeholders instead of actual LDAP base DNs, preventing LemonLDAP from authenticating users via LDAP
- **Fix:** Substituted template variables with correct LDAP base DNs matching the project's domain configuration
- **Files modified:** twake_db/ldap/bootstrap/users.ldif
- **Verification:** user1/user1 login confirmed working by user in browser
- **Committed in:** f18e28a (Task 1 commit)

**2. [Rule 2 - Missing Critical] README /etc/hosts block missing user1-3 home entries**
- **Found during:** Task 3 (human verification)
- **Issue:** User discovered that /etc/hosts entries for user1-home, user2-home, user3-home were missing from the README block. Login redirect to user1-home.twake.local failed with DNS error.
- **Fix:** Will be addressed in Phase 7 (consolidation) — noted as deferred item. README Step 2 now warns about expected redirect behavior.
- **Files modified:** README.md (partial — Step 2 warning added; full /etc/hosts block fix deferred)
- **Verification:** User confirmed warning is helpful; full fix deferred to Phase 7
- **Committed in:** f91fbd6 (Task 2 commit, partial)

**3. [Rule 2 - Missing Critical] README /etc/hosts block formatting prone to copy-paste line-break errors**
- **Found during:** Task 3 (human verification)
- **Issue:** /etc/hosts entries split across lines during copy-paste, causing DNS resolution failures
- **Fix:** Noted for Phase 7 consolidation — deferred item logged
- **Files modified:** None yet (deferred)
- **Verification:** Deferred

---

**Total deviations:** 3 found (1 auto-fixed, 2 deferred to Phase 7)
**Impact on plan:** users.ldif fix was essential for login verification. /etc/hosts issues discovered at verification checkpoint are deferred to Phase 7 consolidation.

## Issues Encountered

- CA trust prerequisite not explicitly called out in the original Step 2 — added as a reminder in the updated README
- Login redirect to user1-home.twake.local (Cozy Stack) caused confusion — expected behavior since Cozy Stack is a later phase; README now warns about this
- /etc/hosts copy-paste line-break issue on user's machine — common pitfall documented for Phase 7 fix

## User Setup Required

None - no external service configuration required for this phase.

## Next Phase Readiness

- Traefik is now the active reverse proxy — all subsequent service groups should route through Traefik labels
- LemonLDAP SSO is live — Phase 5 services can integrate with SSO via the auth portal
- user1-home.twake.local DNS entry needs to be added to the README /etc/hosts block (Phase 7 fix)
- /etc/hosts block formatting should be reviewed in Phase 7 to prevent copy-paste line-break errors

---
*Phase: 04-auth-proxy-layer*
*Completed: 2026-03-22*

## Self-Check: PASSED

- FOUND: .planning/phases/04-auth-proxy-layer/04-01-SUMMARY.md
- FOUND commit f18e28a (Task 1)
- FOUND commit f91fbd6 (Task 2)
