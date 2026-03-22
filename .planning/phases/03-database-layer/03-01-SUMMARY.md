---
phase: 03-database-layer
plan: 01
subsystem: database
tags: [docker, healthcheck, cassandra, mongodb, rabbitmq, ldap, postgres, couchdb, minio, valkey]

# Dependency graph
requires:
  - phase: 02-ssl-network-foundation
    provides: twake-network Docker network that twake_db services attach to
provides:
  - All 8 twake_db containers running and healthy (ldap, postgres, visio-valkey, couchdb, mongodb, rabbitmq, cassandra, minio)
  - Fixed MongoDB healthcheck so quit() executes correctly
  - Fixed RabbitMQ healthcheck with start_period to avoid entrypoint race condition
  - Doubled wrapper.sh timeout so Cassandra survives its 120s start_period
  - README Step 1 updated with correct command, verification, and expected wait time
affects: [04-backend-services, 05-linshare, 06-email-search, 07-final-verification]

# Tech tracking
tech-stack:
  added: []
  patterns:
    - "wrapper.sh health polling: max_attempts=80 (80 x 3s = 240s ceiling) for slow-starting containers like Cassandra"
    - "Docker healthcheck quoting: exec-form test uses bare string for --eval arguments, no outer single quotes"
    - "start_period pattern: add to any service whose entrypoint does stop+restart before ready"

key-files:
  created: []
  modified:
    - twake_db/docker-compose.yml
    - wrapper.sh
    - README.md

key-decisions:
  - "wrapper.sh timeout doubled to 80 attempts (240s) — empirically needed for Cassandra's 120s start_period"
  - "MongoDB healthcheck exec-form: outer single quotes removed so quit() is called as a JS function, not a string literal"
  - "RabbitMQ start_period 15s: prevents health retries from exhausting during entrypoint stop+restart dance"
  - "README minimal viable update: command + verification + wait time only; no full architecture explanation"

patterns-established:
  - "Healthcheck quoting: in exec-form YAML array, --eval values must NOT have outer single quotes — they become JS string literals, not executable code"
  - "Timeout sizing: wrapper.sh max_attempts must exceed (service start_period / 3s) to avoid timing out before Docker even starts health-checking"

requirements-completed: [DEPLOY-01]

# Metrics
duration: 45min
completed: 2026-03-22
---

# Phase 3 Plan 01: Database Layer Summary

**Fixed 3 Docker healthcheck/timing bugs and deployed all 8 twake_db containers to healthy status with corrected README startup instructions**

## Performance

- **Duration:** ~45 min (across two sessions with user verification checkpoint)
- **Started:** 2026-03-22
- **Completed:** 2026-03-22T14:31:46Z
- **Tasks:** 3 (2 auto + 1 human-verify checkpoint)
- **Files modified:** 3

## Accomplishments

- All 8 twake_db containers (ldap, postgres, visio-valkey, couchdb, mongodb, rabbitmq, cassandra, minio) reach healthy status via `./wrapper.sh up -d twake_db`
- MongoDB healthcheck quoting bug fixed: `quit(db.runCommand(...))` now executes as JavaScript, not a string literal
- RabbitMQ start_period added (15s) to survive the entrypoint stop+restart dance before health checks begin
- wrapper.sh Cassandra timeout doubled from 40 to 80 attempts (120s to 240s ceiling) — necessary for 120s start_period
- README Step 1 updated to use `./wrapper.sh up -d twake_db` with verification command, expected wait time, and log troubleshooting hint

## Task Commits

Each task was committed atomically:

1. **Task 1: Fix known blockers and deploy twake_db** - `9314fc2` (fix)
2. **Task 2: Update README database startup step** - `88a6050` (docs)
3. **Task 3: Verify database layer is healthy** - checkpoint approved by user (no code changes)

## Files Created/Modified

- `twake_db/docker-compose.yml` - MongoDB healthcheck quoting fixed; RabbitMQ start_period 15s added
- `wrapper.sh` - max_attempts increased from 40 to 80 for Cassandra compatibility
- `README.md` - Step 1 replaced: uses `./wrapper.sh up -d twake_db`, adds verification command, expected 3-5 min wait, log-check hint

## Decisions Made

- **wrapper.sh timeout to 80:** Cassandra's start_period is 120s; at 40 attempts (120s), the wrapper timed out before Docker even began health-checking. 80 attempts (240s) gives a comfortable margin.
- **MongoDB quoting:** Exec-form YAML array with outer single quotes on `--eval` value caused the JS to be parsed as a string literal. Removing outer quotes lets `quit()` execute.
- **RabbitMQ start_period 15s:** The official entrypoint does a stop+restart during init. Without start_period, 3 retries at 3s interval exhaust in 9s — well before RabbitMQ is actually ready.
- **README minimal update:** Only added what a newcomer needs to succeed: correct command, verification step, and expected duration. Architecture explanation deferred per Phase 3 decision.

## Deviations from Plan

None - plan executed exactly as written. All 3 pre-identified fixes applied cleanly. No additional issues discovered during deployment.

## Issues Encountered

None - the 3 pre-identified fixes from research (Cassandra timeout, MongoDB quoting, RabbitMQ start_period) were sufficient. All 8 containers reached healthy status after applying fixes and running `./wrapper.sh up -d twake_db`.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- Database layer fully operational; all 8 services healthy and accessible within the twake-network
- Phase 4 (backend services) can start containers that depend on postgres, mongodb, rabbitmq, cassandra, and couchdb
- Known blocker from research: wrapper.sh silently omits `linshare_app` from START_ORDER — this affects Phase 5/6, not Phase 4
- LinShare registry (docker-registry.linagora.com:5000) requires Linagora credentials — Phase 5 must document skip path for external users

---
*Phase: 03-database-layer*
*Completed: 2026-03-22*
