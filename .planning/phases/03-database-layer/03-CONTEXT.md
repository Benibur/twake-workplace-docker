# Phase 3: Database Layer - Context

**Gathered:** 2026-03-20
**Status:** Ready for planning

<domain>
## Phase Boundary

Start the twake_db service group following only README instructions. Verify all 8 database services are healthy. Fix any blockers by updating scripts/config AND README before re-executing. This is the first phase where containers are actually started.

</domain>

<decisions>
## Implementation Decisions

### Newbie walkthrough process
- Follow the README exactly as written — execute only documented commands
- On blocker: (1) analyze root cause, (2) fix script/config, (3) update README, (4) clean restart and retry
- Clean restart between fixes: `docker compose down -v` (removes volumes but NOT images — fast, ~seconds)
- This simulates a true first-time deployment after each fix

### Health verification
- Claude's discretion on verification approach
- All 8 services already have health checks in docker-compose.yml (ldap, postgres, valkey, couchdb, mongodb, rabbitmq, cassandra, minio)
- `wrapper.sh` already waits for health checks via `wait_for_repo_health()`
- Cassandra has the longest start time (`start_period: 120s`)

### README update scope
- Minimal viable: command + verification command + estimated wait time
- Add troubleshooting only for blockers actually encountered (not speculative)
- Keep it concise — a newcomer should be able to scan the step quickly

### Claude's Discretion
- Whether `docker compose ps` alone suffices or per-service verification needed
- Exact README formatting for the database startup step
- Which troubleshooting entries to add (depends on what actually breaks)

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Database infrastructure
- `twake_db/docker-compose.yml` — 8 services: ldap, postgres, valkey, couchdb, mongodb, rabbitmq, cassandra, minio. All have health checks.
- `twake_db/compose-wrapper.sh` — Sources `.env`, runs `envsubst` for LDAP config, then `sudo docker compose --env-file ../.env "$@"`
- `wrapper.sh` — Main orchestrator. `wait_for_repo_health()` polls health status for all containers. Max 40 attempts × 3s = 120s timeout per container.

### Current README
- `README.md` — Current deployment section has `cd twake_db && ./compose-wrapper.sh up -d` as Step 1

### Prior context
- `.planning/phases/01-prerequisites/01-CONTEXT.md` — sudo requirement, .env with 3 variables
- `.planning/phases/02-ssl-network-foundation/02-CONTEXT.md` — Network must be created first, certs auto-generated

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- `wrapper.sh up -d twake_db` — starts just the DB layer, with health waiting built in
- `compose-wrapper.sh` — handles LDAP config generation automatically
- All 8 services have health checks — no need to add any

### Established Patterns
- `sudo docker compose --env-file ../.env` — consistent across all wrappers
- Health check pattern: all services use `healthcheck:` blocks with `start_period` for slow starters
- No ports exposed — all services on `twake-network` only

### Integration Points
- This is the first `docker compose up` — the network from Phase 2 must exist
- LDAP `users.ldif.template` uses `$BASE_DOMAIN` and `$LDAP_BASE_DN` from `.env`
- Downstream phases (twake_auth, apps) depend on these databases being healthy

</code_context>

<specifics>
## Specific Ideas

- This is the "moment of truth" — first real containers started
- Cassandra will be the slowest (~2 min start with health check period)
- The newbie should see all 8 containers go healthy before proceeding

</specifics>

<deferred>
## Deferred Ideas

None — discussion stayed within phase scope

</deferred>

---

*Phase: 03-database-layer*
*Context gathered: 2026-03-20*
