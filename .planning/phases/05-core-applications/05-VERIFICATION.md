---
phase: 05-core-applications
verified: 2026-03-23T00:00:00Z
status: passed
score: 8/8 must-haves verified
re_verification: false
---

# Phase 5: Core Applications Verification Report

**Phase Goal:** Meet, LinShare, OnlyOffice, and Calendar each start and serve their UI following only README instructions
**Verified:** 2026-03-23
**Status:** passed
**Re-verification:** No — initial verification

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
|---|-------|--------|----------|
| 1 | OnlyOffice Document Server is healthy and accessible at https://onlyoffice.twake.local | VERIFIED | Container `onlyoffice-documentserver` shows `(healthy)` in `docker compose ps`; `curl -skL` returns HTTP 200 (302 redirect -> 200) |
| 2 | LinShare skip path is clearly documented in README for users without registry credentials | VERIFIED | README Step 5 titled "Optional — requires Linagora registry"; explicit skip instruction at line 440; prerequisites section also warns at line 191 |
| 3 | README deployment steps match wrapper.sh START_ORDER (onlyoffice -> meet -> linshare -> calendar) | VERIFIED | Steps 3/4/5/6 confirmed at lines 400/418/438/450; order matches wrapper.sh START_ORDER |
| 4 | Meet UI is accessible at https://meet.twake.local | VERIFIED | `curl -sk` returns HTTP 200; visio-livekit and visio-backend show `(healthy)`, visio-frontend running |
| 5 | Calendar UI is accessible at https://calendar.twake.local | VERIFIED | `curl -skL` returns HTTP 200 (302 redirect -> 200); tcalendar-side-service shows `(healthy)`; all 7 containers running |
| 6 | All 3 core apps (OnlyOffice, Meet, Calendar) are running simultaneously | VERIFIED | All three `docker compose ps` calls confirm containers live 12+ hours; no restarts observed |
| 7 | Each README step 3-6 has command, expected wait time, verification command, and verification URL | VERIFIED | All four steps confirmed at lines 400-466; each has `./wrapper.sh up -d`, bold expected wait, `docker compose ps` verification, and HTTPS Verification URL |
| 8 | No old `cd <app> && ./compose-wrapper.sh` pattern remains in Steps 3-6 | VERIFIED | `grep -n "cd.*compose-wrapper"` returns no matches in README |

**Score:** 8/8 truths verified

---

### Required Artifacts

| Artifact | Expected | Status | Details |
|----------|----------|--------|---------|
| `onlyoffice_app/compose-wrapper.sh` | Consistent wrapper script for OnlyOffice matching other services | VERIFIED | Exists, executable (`test -x` passes), 16 lines, follows meet_app pattern: `set -e`, sources `.env`, delegates to `sudo docker compose --env-file ../.env "$@"` |
| `README.md` | Updated Steps 3-6 with correct order, verification URLs, and LinShare skip note | VERIFIED | Steps 3-6 at lines 400-466 confirmed: OnlyOffice (Step 3), Meet (Step 4), LinShare optional (Step 5), Calendar (Step 6); each has HTTPS URL |
| `meet_app/docker-compose.yml` | Meet services with corrected LIVEKIT_API_URL | VERIFIED | Line 63: `LIVEKIT_API_URL: http://livekit:7880` (Docker service DNS, not localhost) |
| `calendar_app/docker-compose.yml` | Calendar services (sabre_dav, side-service, 5 frontends) | VERIFIED | All 7 containers confirmed running in live `docker compose ps` output |

---

### Key Link Verification

| From | To | Via | Status | Details |
|------|----|-----|--------|---------|
| `wrapper.sh` | `onlyoffice_app/compose-wrapper.sh` | wrapper.sh checks for compose-wrapper.sh (lines 135-139) and invokes it | WIRED | `grep` confirms pattern `compose-wrapper\.sh` at wrapper.sh lines 135 and 137/139; onlyoffice_app/compose-wrapper.sh exists |
| `meet_app backend` | `twake_db postgres (visio/meet DB)` | `DB_HOST: postgres`, `DB_NAME: meet`, `DB_USER: visio` in docker-compose.yml | WIRED | Lines 53-57 in meet_app/docker-compose.yml; visio-backend container is healthy confirming the connection succeeds |
| `calendar_app side-service` | `twake_auth CA cert` | `keytool -importcert` in calendar_app/compose-wrapper.sh | WIRED | Line 72 in calendar_app/compose-wrapper.sh confirmed; tcalendar-side-service shows healthy after CA import + restart |

---

### Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
|-------------|-------------|-------------|--------|----------|
| DEPLOY-03 | 05-02-PLAN.md | Meet application starts and is accessible following only README instructions | SATISFIED | https://meet.twake.local returns HTTP 200; visio-livekit + visio-backend healthy; README Step 4 documents the deployment |
| DEPLOY-04 | 05-01-PLAN.md | LinShare application starts and is accessible following only README instructions | SATISFIED | Satisfied by documented skip path per project decision (no registry access); README Step 5 explicitly marks LinShare optional with clear skip instruction for users without Linagora credentials |
| DEPLOY-05 | 05-01-PLAN.md | OnlyOffice application starts and is accessible following only README instructions | SATISFIED | https://onlyoffice.twake.local returns HTTP 200 (via 302 redirect); onlyoffice-documentserver healthy; README Step 3 documents the deployment |
| DEPLOY-06 | 05-02-PLAN.md | Calendar application starts and is accessible following only README instructions | SATISFIED | https://calendar.twake.local returns HTTP 200 (via 302 redirect); tcalendar-side-service healthy; README Step 6 documents the deployment |

No orphaned requirements: all four DEPLOY-03/04/05/06 are claimed by plans and confirmed satisfied.

---

### Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
|------|------|---------|----------|--------|
| `README.md` | 472 | Steps 7-9 still use `cd <app> && ./compose-wrapper.sh up -d && cd ..` pattern | Info | Phase 6 scope — Steps 7-9 (TMail, Cozy Stack, Chat) are intentionally untouched per plan; not a blocker for phase 5 goal |
| `onlyoffice_app/compose-wrapper.sh` | 15 | `sudo docker compose` — sudo fails in non-interactive shells (fingerprint auth) | Warning | Documented deviation in 05-01-SUMMARY.md; actual deployment succeeded without sudo via docker group membership; README instructs users to run interactively where sudo works |

---

### Human Verification Required

All three UIs were browser-verified as part of the phase 05-02 human checkpoint (Task 3). The checkpoint gate was marked approved by the user with all three UIs confirmed:

1. OnlyOffice welcome page at https://onlyoffice.twake.local
2. Meet video conferencing interface at https://meet.twake.local
3. Calendar interface at https://calendar.twake.local (via incognito session to avoid SSO cookie conflict)

No additional human verification is required.

---

### Gaps Summary

No gaps. All eight observable truths are verified, all four requirements are satisfied, all artifacts exist and are substantive, all key links are wired.

**Known non-blocking items (deferred to Phase 7):**

- SSO session conflict when navigating from Meet to Calendar in the same browser session (OIDC state cookie interference). Workaround: use incognito/clean session. Documented in 05-02-SUMMARY.md for Phase 7 README troubleshooting section.
- `sudo docker compose` in compose-wrapper.sh scripts fails in non-interactive executors — users running interactively are unaffected. No README change needed for now; Phase 7 may revisit.

---

## Commit Verification

All documented commits confirmed in git history:

| Commit | Description |
|--------|-------------|
| `c0f3f40` | feat(05-01): create OnlyOffice compose-wrapper.sh and deploy OnlyOffice |
| `0afaa39` | docs(05-01): rewrite README Steps 3-6 with correct START_ORDER and LinShare skip |
| `35c3a3c` | feat(05-02): deploy Meet application (visio-livekit, backend, frontend) |

---

_Verified: 2026-03-23_
_Verifier: Claude (gsd-verifier)_
