---
phase: 06-remaining-applications
plan: 02
subsystem: infra
tags: [cozy, cozy-stack, chat, synapse, matrix, tmail, docker-compose, wrapper-sh, full-stack]

# Dependency graph
requires:
  - phase: 06-01-remaining-applications
    provides: "TMail deployed healthy; chat_app -it bug fixed; linshare_app in wrapper.sh"
  - phase: 05-core-applications
    provides: "wrapper.sh established pattern; core apps (calendar, meet, onlyoffice) running"
  - phase: 04-auth-proxy-layer
    provides: "LDAP, LEMON-LDAP-NG, Traefik — all Cozy and Chat dependencies"
  - phase: 03-database-layer
    provides: "CouchDB (twake_db) — Cozy Stack backend dependency"
provides:
  - "Cozy Stack deployed: cozyt healthy, patcher-cozy exited(0), 3 user instances created"
  - "Chat application deployed: synapse healthy, tom/fed/chat-frontend running"
  - "README Steps 8-9 rewritten with wrapper.sh pattern, wait times, and verification URLs"
  - "Full stack verified: TMail + Cozy + Chat all accessible simultaneously with no crash loops (34 containers)"
affects: [07-documentation-review]

# Tech tracking
tech-stack:
  added: [cozy-stack, patcher-cozy, synapse, tom, fed, chat-frontend]
  patterns: [wrapper.sh up -d <app> deployment pattern, envsubst config generation from templates]

key-files:
  created: []
  modified:
    - README.md

key-decisions:
  - "Cozy patcher-cozy Exited(0) is correct behavior — runs once to create user instances then terminates"
  - "Chat first-run build time documented as 5-15 minutes — two Docker images (tom and fed) built from source"
  - "Full stack stability confirmed at 34 containers with no crash loops after all 9 service groups deployed"

patterns-established:
  - "Pattern 1: wrapper.sh up -d <app_name> canonical deployment pattern applies to all remaining apps including cozy_stack and chat_app"
  - "Pattern 2: patcher-cozy is a run-once init container; Exited(0) is healthy terminal state, not a failure"

requirements-completed: [DEPLOY-08, DEPLOY-09, DEPLOY-10]

# Metrics
duration: ~25min
completed: 2026-03-23
---

# Phase 6 Plan 02: Cozy Stack and Chat Deployment Summary

**Cozy Stack (3 user instances via patcher-cozy) and Chat (synapse + tom + fed) deployed; README Steps 8-9 rewritten; full 34-container stack verified accessible with no crash loops**

## Performance

- **Duration:** ~25 min
- **Started:** 2026-03-23T17:18:08Z
- **Completed:** 2026-03-23T17:45:00Z
- **Tasks:** 2 (1 auto + 1 human-verify)
- **Files modified:** 1

## Accomplishments

- Deployed Cozy Stack: cozy-stack (cozyt) healthy, patcher-cozy Exited(0) after creating 3 user instances (user1, user2, user3)
- Deployed Chat application: synapse healthy, tom/fed images built from source (~5-15 min), chat frontend accessible
- Rewrote README Steps 8-9 from old `cd && compose-wrapper.sh` pattern to `./wrapper.sh up -d cozy_stack` and `./wrapper.sh up -d chat_app` with wait times and verification URLs
- Human verified full stack: TMail (https://mail.twake.local), Cozy (https://user1.twake.local), Chat (https://chat.twake.local/web/) all accessible simultaneously; 34 containers running, zero crash loops

## Task Commits

Each task was committed atomically:

1. **Task 1: Deploy Cozy Stack and Chat, rewrite README Steps 8-9** - `2b935a6` (feat)
2. **Task 2: Verify full stack in browser** - human-verify checkpoint (no code commit — verification only)

## Files Created/Modified

- `README.md` - Steps 8-9 rewritten: `./wrapper.sh up -d cozy_stack` with 1-2 min wait and verification URL; `./wrapper.sh up -d chat_app` with 5-15 min first-run build warning and verification URL

## Decisions Made

- **patcher-cozy Exited(0) documented as expected**: README Step 8 explicitly notes this is normal — it's a run-once init container that creates Cozy user instances then terminates
- **Chat first-run build time**: 5-15 minutes documented prominently in README Step 9 — two Docker images (tom, fed) built from local Dockerfiles on first run; subsequent runs use cache (~1 min)
- **Full stack stability confirmed**: 34 containers running with no restart loops after all 9 service groups deployed together

## Deviations from Plan

None - plan executed exactly as written.

## Issues Encountered

None.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- All 9 service groups deployed and verified accessible
- Full stack stable at 34 containers with no crash loops
- Phase 06 complete — all remaining applications deployed
- Phase 07 (documentation review) can proceed: all services are live for documentation verification

---
*Phase: 06-remaining-applications*
*Completed: 2026-03-23*
