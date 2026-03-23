---
phase: 06-remaining-applications
verified: 2026-03-23T18:10:00Z
status: passed
score: 9/9 must-haves verified
re_verification: false
---

# Phase 6: Remaining Applications Verification Report

**Phase Goal:** TMail, Cozy Stack, and Chat start and are accessible; the full stack runs together without port conflicts or resource exhaustion
**Verified:** 2026-03-23T18:10:00Z
**Status:** PASSED
**Re-verification:** No — initial verification

---

## Goal Achievement

### Observable Truths

| #  | Truth                                                                                    | Status     | Evidence                                                                         |
|----|------------------------------------------------------------------------------------------|------------|----------------------------------------------------------------------------------|
| 1  | wrapper.sh includes linshare_app in REPOS, START_ORDER, and STOP_ORDER                  | VERIFIED   | Lines 17, 23, 24 — grep -c returns 3                                             |
| 2  | chat_app/compose-wrapper.sh line 52 uses -i instead of -it                               | VERIFIED   | Line 52: `sudo docker exec -i chat_app-synapse-1 update-ca-certificates`        |
| 3  | TMail (OpenSearch + tmail-backend + tmail-web) is healthy and accessible                  | VERIFIED   | opensearch healthy, tmail-backend healthy; curl https://mail.twake.local → 200   |
| 4  | README Step 7 uses ./wrapper.sh up -d tmail_app with wait time and verification URL      | VERIFIED   | Line 471 matches; wait time and URL present                                      |
| 5  | Cozy Stack is healthy and user1 instance is accessible                                   | VERIFIED   | cozyt healthy; curl https://user1.twake.local → 303 (redirect to Cozy home)     |
| 6  | patcher-cozy exits with code 0 (user instances created)                                  | VERIFIED   | `patcher-cozy Exited (0)` confirmed via docker ps -a                             |
| 7  | Chat application starts without TTY error and web UI is accessible                       | VERIFIED   | synapse healthy; curl https://chat.twake.local/web/ → 200                        |
| 8  | README Steps 8-9 use ./wrapper.sh pattern with wait times and verification URLs          | VERIFIED   | Lines 495 and 515; 5-15 min warning at line 518                                  |
| 9  | All service groups run together with no containers in restart loops                       | VERIFIED   | `docker ps --filter status=restarting` returns 0 containers; 34 running total    |

**Score:** 9/9 truths verified

---

### Required Artifacts

| Artifact                          | Expected                                           | Status     | Details                                                                  |
|-----------------------------------|----------------------------------------------------|------------|--------------------------------------------------------------------------|
| `wrapper.sh`                      | linshare_app in REPOS dict, START_ORDER, STOP_ORDER | VERIFIED  | 3 occurrences confirmed (lines 17, 23, 24)                               |
| `chat_app/compose-wrapper.sh`     | Fixed TTY bug — docker exec -i (no -t)             | VERIFIED   | Line 52 confirmed; grep for `-it` returns 0                              |
| `README.md`                       | Step 7 TMail deployment with wrapper.sh pattern     | VERIFIED   | `./wrapper.sh up -d tmail_app` at line 471                               |
| `README.md`                       | Steps 8-9 with wrapper.sh pattern                   | VERIFIED   | `./wrapper.sh up -d cozy_stack` at line 495; `./wrapper.sh up -d chat_app` at line 515 |
| `README.md`                       | Step 9 documents 5-15 min build time for first run  | VERIFIED   | Line 518 confirms text present                                           |

---

### Key Link Verification

| From       | To                              | Via                        | Status   | Details                                                            |
|------------|---------------------------------|----------------------------|----------|--------------------------------------------------------------------|
| wrapper.sh | linshare_app/compose-wrapper.sh | REPOS dict entry            | WIRED    | `["linshare_app"]="${BASE_DIR}/linshare_app"` at line 17          |
| README.md  | wrapper.sh                      | Step 7 command              | WIRED    | `./wrapper.sh up -d tmail_app` at line 471                         |
| README.md  | wrapper.sh                      | Step 8 command              | WIRED    | `./wrapper.sh up -d cozy_stack` at line 495                        |
| README.md  | wrapper.sh                      | Step 9 command              | WIRED    | `./wrapper.sh up -d chat_app` at line 515                          |

---

### Requirements Coverage

| Requirement | Source Plan | Description                                                              | Status    | Evidence                                                                   |
|-------------|-------------|--------------------------------------------------------------------------|-----------|----------------------------------------------------------------------------|
| DEPLOY-07   | 06-01-PLAN  | TMail application starts and is accessible following only README instructions | SATISFIED | TMail healthy (opensearch + tmail-backend); curl → 200; README Step 7 rewritten |
| DEPLOY-08   | 06-02-PLAN  | Cozy Stack starts and is accessible following only README instructions   | SATISFIED | cozyt healthy; patcher-cozy Exited(0); curl → 303; README Step 8 rewritten |
| DEPLOY-09   | 06-02-PLAN  | Chat application starts and is accessible following only README instructions | SATISFIED | synapse healthy; curl → 200; -it TTY bug fixed; README Step 9 rewritten  |
| DEPLOY-10   | 06-01-PLAN + 06-02-PLAN | Full stack runs together without port conflicts or resource exhaustion | SATISFIED | 34 containers running; 0 crash-looping; all 3 apps simultaneously accessible |

No orphaned requirements — all 4 requirement IDs (DEPLOY-07, DEPLOY-08, DEPLOY-09, DEPLOY-10) are claimed across the two plans and verified in the codebase.

---

### Live State Verification (at time of verification)

| Check                                           | Expected         | Actual   | Status   |
|-------------------------------------------------|------------------|----------|----------|
| `docker ps --filter status=restarting` count    | 0                | 0        | PASS     |
| `curl -sk https://mail.twake.local` HTTP code   | 200 or 302       | 200      | PASS     |
| `curl -sk https://user1.twake.local` HTTP code  | 200 or 303       | 303      | PASS     |
| `curl -sk https://chat.twake.local/web/` code   | 200              | 200      | PASS     |
| `docker ps` container count                     | 30+              | 34       | PASS     |
| `grep -c "linshare_app" wrapper.sh`             | 3                | 3        | PASS     |
| `grep "exec -i" chat_app/compose-wrapper.sh`    | line 52 matches  | line 52  | PASS     |
| patcher-cozy status                             | Exited (0)       | Exited (0) | PASS   |
| opensearch STATUS                               | healthy          | healthy  | PASS     |
| tmail-backend STATUS                            | healthy          | healthy  | PASS     |
| cozyt STATUS                                    | healthy          | healthy  | PASS     |
| chat_app-synapse-1 STATUS                       | healthy          | healthy  | PASS     |

---

### Commit Verification

All commits documented in SUMMARYs exist in git history:

| Commit    | Description                                               | Verified |
|-----------|-----------------------------------------------------------|----------|
| `07ce449` | fix(06-01): add linshare_app to wrapper.sh and fix chat_app -it TTY bug | YES |
| `ec8e171` | feat(06-01): deploy TMail and rewrite README Step 7       | YES      |
| `2b935a6` | feat(06-02): deploy Cozy Stack and Chat, rewrite README Steps 8-9 | YES |

---

### Anti-Patterns Found

None detected. No TODOs, FIXMEs, placeholder stubs, or empty implementations found in modified files.

---

### Human Verification Required

The PLAN included a blocking human-verify checkpoint (Task 2 of Plan 02). Per 06-02-SUMMARY.md, a human verified all three apps were accessible in the browser simultaneously, confirmed 34 containers running, and confirmed zero crash loops. This checkpoint is marked complete.

No additional human verification is required — all live checks were run programmatically and passed.

---

## Summary

Phase 6 goal is fully achieved. All three remaining applications are deployed and accessible:

- **TMail** (mail.twake.local): OpenSearch and tmail-backend both healthy; web UI returns HTTP 200
- **Cozy Stack** (user1.twake.local): cozyt healthy; patcher-cozy exited cleanly after creating 3 user instances; redirects correctly
- **Chat** (chat.twake.local/web/): synapse healthy; tom and fed images built from source; web UI returns HTTP 200

Infrastructure fixes landed cleanly:
- wrapper.sh correctly registers linshare_app in REPOS, START_ORDER, and STOP_ORDER (3 occurrences)
- chat_app/compose-wrapper.sh line 52 no longer contains the -it TTY flag

README Steps 7-9 all use the canonical `./wrapper.sh up -d <app>` pattern with wait times and verification URLs.

The full stack runs at 34 containers with zero crash loops — meeting the DEPLOY-10 requirement for no port conflicts or resource exhaustion.

---

_Verified: 2026-03-23T18:10:00Z_
_Verifier: Claude (gsd-verifier)_
