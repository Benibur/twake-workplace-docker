# Phase 3: Database Layer - Research

**Researched:** 2026-03-20
**Domain:** Docker Compose service orchestration — 8 database services
**Confidence:** HIGH (all findings from direct code inspection of the actual files)

## Summary

Phase 3 is a "run it and fix it" phase. The goal is to start the `twake_db` service group using `./wrapper.sh up -d twake_db`, confirm all 8 services reach healthy status, and update the README with the correct command and verification step. There are no external libraries to research — all the evidence lives in the repository itself.

Direct inspection of `wrapper.sh`, `twake_db/docker-compose.yml`, and `twake_db/compose-wrapper.sh` reveals several structural issues that will likely cause failures or confusion on a first run. These are documented below with high confidence because they come from reading the actual code, not from web searches or assumptions.

The single biggest risk is the Cassandra timing conflict: `wrapper.sh` gives each repo a 120-second timeout (40 attempts × 3s), but Cassandra's Docker health check `start_period` is also 120s — meaning Docker won't even begin checking Cassandra's health until the wrapper's timeout may have already expired. This will likely cause `./wrapper.sh up -d twake_db` to exit with a timeout error even when Cassandra would eventually become healthy.

**Primary recommendation:** Execute the command, observe what breaks, fix scripts/config and README before re-executing. Expect the Cassandra timing issue and the MongoDB healthcheck quoting bug to surface first.

---

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions
- Follow the README exactly as written — execute only documented commands
- On blocker: (1) analyze root cause, (2) fix script/config, (3) update README, (4) clean restart and retry
- Clean restart between fixes: `docker compose down -v` (removes volumes but NOT images — fast, ~seconds)
- This simulates a true first-time deployment after each fix

### Claude's Discretion
- Whether `docker compose ps` alone suffices or per-service verification needed
- Exact README formatting for the database startup step
- Which troubleshooting entries to add (depends on what actually breaks)

### Deferred Ideas (OUT OF SCOPE)
None — discussion stayed within phase scope
</user_constraints>

---

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|-----------------|
| DEPLOY-01 | Database layer (twake_db) starts successfully following only README instructions | Identified 3 likely blockers (Cassandra timing, MongoDB healthcheck quoting, README command mismatch) that must be resolved for this to pass. Each blocker follows the fix-then-retry pattern. |
</phase_requirements>

---

## Standard Stack

This phase has no library choices to make. The stack is fixed by the existing `docker-compose.yml`.

### Services in twake_db (all 8)

| Service | Image | Purpose | Health Check Method |
|---------|-------|---------|-------------------|
| ldap | osixia/openldap:1.5.0 | Directory service, user auth | `ldapsearch -x` |
| postgres | postgres:16 | Relational DB (Meet, LinShare, LemonLDAP) | `pg_isready -U postgres` |
| valkey | bitnamilegacy/valkey | In-memory cache (Redis replacement) | `valkey-cli ping` |
| couchdb | couchdb:3.3.3 | Document store (Cozy Stack) | `curl http://localhost:5984/_up` |
| mongodb | mongo:6 | Document store (LinShare) | `mongosh --eval ping` |
| rabbitmq | rabbitmq:3.13.3-management | Message broker (TMail) | `rabbitmq-diagnostics ping` |
| cassandra | bitnamilegacy/cassandra:4.1.7 | Wide-column store (Chat/Matrix) | `cqlsh -e "describe keyspaces"` |
| minio | bitnamilegacy/minio:2025.2.7 | Object storage | `curl http://localhost:9000/minio/health/live` |

### Key configuration facts
- All services are on `twake-network` (external, must exist from Phase 2)
- No ports are exposed to the host — all internal to `twake-network`
- All services use named volumes (declared at bottom of `docker-compose.yml`)
- All services have `restart: unless-stopped` or `restart: always`

---

## Architecture Patterns

### How wrapper.sh starts twake_db

```
./wrapper.sh up -d twake_db
  → run_repo("up", "twake_db", "", "-d")
    → cd twake_db/
    → ./compose-wrapper.sh up -d          # has compose-wrapper.sh
      → source ../.env
      → envsubst on ldap/bootstrap/users.ldif.template → ldap/bootstrap/users.ldif
      → sudo docker compose --env-file ../.env up -d
    → wait_for_repo_health("twake_db")    # polls until healthy
      → docker compose ps -q              # lists container IDs
      → for each container: poll until healthy (40×3s = 120s max)
```

### compose-wrapper.sh behavior

When called with `up`:
1. Sources `../.env` to get `BASE_DOMAIN`, `LDAP_BASE_DN`, `MAIL_DOMAIN`
2. Runs `envsubst '$BASE_DOMAIN $LDAP_BASE_DN' < ldap/bootstrap/users.ldif.template > ldap/bootstrap/users.ldif`
3. Checks the output file exists
4. Passes all original arguments to `sudo docker compose --env-file ../.env "$@"`

The `ldap` service mounts `./ldap/bootstrap` as the bootstrap directory, so `users.ldif` is correctly placed for the LDAP container to ingest on first start.

### Health check timing table

| Service | start_period | interval | retries | Max docker wait |
|---------|-------------|---------|---------|----------------|
| ldap | 30s | 30s | 5 | 30s + 150s = 180s |
| postgres | 10s | 5s | 5 | 10s + 25s = 35s |
| valkey | 10s | 30s | 3 | 10s + 90s = 100s |
| couchdb | 10s | 30s | 3 | 10s + 90s = 100s |
| mongodb | 40s | 10s | 10 | 40s + 100s = 140s |
| rabbitmq | none | 3s | 3 | 0s + 9s = 9s |
| cassandra | **120s** | 30s | 10 | **120s + 300s = 420s** |
| minio | none | 30s | 5 | 0s + 150s = 150s |

### wrapper.sh health polling budget

`wait_for_repo_health` polls each container sequentially (not in parallel):
- 40 attempts × 3s sleep = **120 seconds per container**
- Starts counting from when `docker compose up -d` returns (containers launching)
- Polls in the order `docker compose ps -q` returns them

---

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Health waiting | Custom sleep loops | `wait_for_repo_health()` in wrapper.sh | Already implemented |
| LDAP config generation | Manual file editing | `compose-wrapper.sh` + `envsubst` | Already wired |
| Container teardown | Custom cleanup | `docker compose down -v` | Standard, removes volumes cleanly |

---

## Common Pitfalls

### Pitfall 1: Cassandra timing conflict (HIGH likelihood of failure)

**What goes wrong:** `wrapper.sh up -d twake_db` exits with "Timeout waiting for cassandra to become healthy" even though Cassandra is still starting up normally.

**Root cause:** `wait_for_repo_health` polls containers sequentially with a 120-second budget per container. Cassandra's `start_period` is 120s — Docker won't run its health check until 120s after container start. By the time `wait_for_repo_health` reaches `cassandra` in the list, that 120s window overlaps badly with the wrapper's own 120s timeout. The wrapper may time out while Docker is still in the `start_period` grace window (health status is `starting`, not `healthy` or `unhealthy`).

**How to detect:** `docker inspect cassandra --format '{{.State.Health.Status}}'` returns `starting` when the wrapper times out.

**Fix options:**
- Option A: Increase `wait_for_repo_health` `max_attempts` (e.g., 80×3s = 240s) to give Cassandra room after its start_period
- Option B: Add a Cassandra-specific note in the README telling the user to wait 3-4 minutes and re-check manually
- Option C: Poll `docker compose ps` in a loop instead of container-by-container to catch all-healthy at once

**Warning signs:** Wrapper exits before 4 minutes have elapsed from container start.

### Pitfall 2: MongoDB healthcheck shell quoting bug (HIGH likelihood of silent failure)

**What goes wrong:** The MongoDB health check may fail immediately due to shell quoting.

**Root cause:** In `docker-compose.yml`, the MongoDB test is:
```yaml
test:
  ["CMD", "mongosh", "--quiet", "--eval", "'quit(db.runCommand({ ping: 1 }).ok ? 0 : 2)'"]
```
The single-quoted string `'quit(...)'` is passed as a literal argument to `mongosh`. In mongosh, single quotes are not part of JavaScript syntax — `'quit(...)'` evaluates fine as a string literal in JavaScript, but `quit(...)` is a shell-function call. However `mongosh --eval` executes the string as JavaScript, not shell. The inner single quotes inside a JSON array argument mean the literal string passed to mongosh is `'quit(db.runCommand({ ping: 1 }).ok ? 0 : 2)'` — this is a JavaScript string literal (not a function call), evaluating to a truthy string, which means the quit call is never made, exit code is 0, and the health check always passes trivially.

**Actual impact:** Health check passes vacuously. MongoDB may not be ready but Docker reports healthy. This could mask a real startup failure.

**Verification:** Check MongoDB logs: `docker logs mongodb --tail 20`.

**Fix:** Change the health check eval string to remove the outer single quotes:
```yaml
test: ["CMD", "mongosh", "--quiet", "--eval", "quit(db.runCommand({ ping: 1 }).ok ? 0 : 2)"]
```

### Pitfall 3: README command mismatch

**What goes wrong:** A newbie follows the README "Step 1: Start Databases" which says `cd twake_db && ./compose-wrapper.sh up -d`. This bypasses `wrapper.sh` entirely — no health waiting, no dependency checking.

**Root cause:** The README's per-service steps use `cd && ./compose-wrapper.sh` directly. The correct command for this phase is `./wrapper.sh up -d twake_db` which handles health polling.

**Fix:** Update README to use `./wrapper.sh up -d twake_db` as the canonical command for this step.

### Pitfall 4: RabbitMQ entrypoint race condition (MEDIUM likelihood)

**What goes wrong:** RabbitMQ health check (`rabbitmq-diagnostics ping`) fires every 3s with no `start_period`. The custom `entrypoint.sh` starts RabbitMQ detached, configures it, stops it, then restarts in foreground. During the stop+restart window, the health check may fire and fail 3 times in rapid succession, marking the container as unhealthy.

**Root cause:** No `start_period` on the RabbitMQ health check means Docker begins checking immediately. The entrypoint's stop+restart cycle creates a brief unavailability window.

**Verification:** `docker inspect rabbitmq --format '{{.State.Health.Status}}'` — if `unhealthy`, check logs: `docker logs rabbitmq --tail 30`.

**Fix:** Add `start_period: 15s` to the RabbitMQ health check to give the entrypoint time to complete.

### Pitfall 5: twake-network must exist before starting

**What goes wrong:** `docker compose up` fails immediately with a network error because `twake-network` doesn't exist.

**Root cause:** `twake_db/docker-compose.yml` declares `twake-network` as `external: true`. It must be created in Phase 2.

**How to detect:** Error message: `network twake-network declared as external, but could not be found`.

**Fix:** Verify `docker network ls | grep twake-network` returns a result before executing the startup command. This should already be covered by Phase 2 completing successfully.

### Pitfall 6: compose-wrapper.sh `set -e` with missing .env

**What goes wrong:** If `.env` doesn't exist at `../env` relative to `twake_db/`, the `source ../.env` line causes `compose-wrapper.sh` to exit (because of `set -e`), which causes `wrapper.sh` to also exit (it also uses `set -e`).

**How to detect:** Error: `../env: No such file or directory` in the output.

**Fix:** Ensure `.env` is copied from `.env.example` in Phase 1. Document this dependency clearly.

### Pitfall 7: LDAP bootstrap files already rendered (non-fresh restart)

**What goes wrong:** If `ldap/bootstrap/users.ldif` exists from a previous run and its content matches the old domain, a domain change in `.env` won't take effect. The `compose-wrapper.sh` does re-render on every `up`, so this is only an issue if someone manually edits `users.ldif` directly.

**Note:** This is unlikely to be a blocker but good to know — the template is always re-rendered on `up`.

---

## Code Examples

### Clean restart between fix attempts
```bash
# From the project root — removes volumes, keeps images cached
sudo docker compose -f twake_db/docker-compose.yml down -v

# Or using the wrapper (no -v support, so use compose directly for volume removal):
# Note: wrapper.sh down does not pass -v, so use docker compose directly for clean restart
```

### Verify all twake_db containers are healthy
```bash
# Quick check — shows STATUS column
sudo docker compose -f twake_db/docker-compose.yml ps

# Health status only (more precise)
for name in ldap postgres visio-valkey couchdb mongodb rabbitmq cassandra minio; do
  status=$(sudo docker inspect --format '{{.State.Health.Status}}' "$name" 2>/dev/null || echo "not found")
  echo "$name: $status"
done
```

### Check Cassandra specifically (slowest)
```bash
# Cassandra start_period is 120s; check after 3+ minutes
sudo docker inspect cassandra --format '{{.State.Health.Status}}'
sudo docker logs cassandra --tail 30
```

### Increase wrapper.sh timeout temporarily for debugging
```bash
# In wrapper.sh, find wait_for_repo_health:
# local max_attempts=40   →  change to 80 (4 minutes)
# local sleep=3           →  already 3
```

### Verify LDAP bootstrap rendered correctly
```bash
# After compose-wrapper.sh runs:
cat twake_db/ldap/bootstrap/users.ldif | head -5
# Should show dc=twake,dc=local (or your BASE_DOMAIN)
```

### Fixed MongoDB healthcheck (no outer single quotes)
```yaml
# In twake_db/docker-compose.yml — mongodb service:
healthcheck:
  test: ["CMD", "mongosh", "--quiet", "--eval", "quit(db.runCommand({ ping: 1 }).ok ? 0 : 2)"]
  start_period: 40s
  interval: 10s
  timeout: 10s
  retries: 10
```

### Fixed RabbitMQ healthcheck (add start_period)
```yaml
# In twake_db/docker-compose.yml — rabbitmq service:
healthcheck:
  test: rabbitmq-diagnostics -q ping
  interval: 3s
  timeout: 30s
  retries: 3
  start_period: 15s
```

---

## State of the Art

| Old Approach | Current Approach | Notes |
|--------------|-----------------|-------|
| `cd twake_db && ./compose-wrapper.sh up -d` | `./wrapper.sh up -d twake_db` | README currently documents the old approach; Phase 3 should fix this |
| Manual health polling | `wait_for_repo_health()` in wrapper.sh | Already implemented but has timeout sizing issue |

**Deprecated/outdated:**
- README "Step 1: Start Databases" uses direct `compose-wrapper.sh` invocation — this bypasses the health wait logic. Should be replaced with `wrapper.sh` invocation.

---

## Open Questions

1. **Cassandra timing fix — which approach?**
   - What we know: wrapper has 120s timeout, Cassandra needs 120s+ just for start_period
   - What's unclear: whether increasing `max_attempts` in `wrapper.sh` is the right fix, or whether a README note suffices
   - Recommendation: During execution, measure actual Cassandra startup time, then choose the minimal fix (likely increase max_attempts to 80+ in wrapper.sh)

2. **MongoDB healthcheck quoting — actual behavior**
   - What we know: The quoting is technically incorrect for making `quit()` a function call
   - What's unclear: Whether `mongosh` handles `'quit(...)'` as a callable or as a string literal; this depends on mongosh's JS evaluation
   - Recommendation: Test during execution with `docker exec mongodb mongosh --quiet --eval "'quit(db.runCommand({ ping: 1 }).ok ? 0 : 2)'"` to observe actual behavior. Fix the quotes if the container ever reports unhealthy.

3. **`docker compose down -v` from root vs. from twake_db/**
   - What we know: `docker compose` needs to know which compose file to use
   - What's unclear: whether `sudo docker compose down -v` from project root works or needs `-f twake_db/docker-compose.yml`
   - Recommendation: Use explicit `-f` flag for clean restarts to be unambiguous.

---

## Validation Architecture

nyquist_validation is enabled in `.planning/config.json`.

### Test Framework

| Property | Value |
|----------|-------|
| Framework | None — this is an infrastructure/operations phase, not a code phase |
| Config file | N/A |
| Quick run command | `sudo docker compose -f twake_db/docker-compose.yml ps` |
| Full suite command | Manual health check loop (see Code Examples) |

### Phase Requirements → Test Map

| Req ID | Behavior | Test Type | Automated Command | File Exists? |
|--------|----------|-----------|-------------------|-------------|
| DEPLOY-01 | All 8 twake_db containers reach `healthy` status | smoke | `sudo docker compose -f twake_db/docker-compose.yml ps` — all rows show `healthy` in STATUS | N/A — manual verification |
| DEPLOY-01 | `./wrapper.sh up -d twake_db` exits 0 | smoke | Manual execution | N/A |
| DEPLOY-01 | README instructions alone are sufficient | acceptance | Execute documented commands only, observe result | N/A |

**Note:** DEPLOY-01 cannot be fully automated in < 30 seconds — Cassandra alone takes 2+ minutes. Verification is necessarily manual/observational, not unit-testable.

### Sampling Rate

- **Per task commit:** `sudo docker compose -f twake_db/docker-compose.yml ps` (observe STATUS column)
- **Per wave merge:** Full health check loop across all 8 containers
- **Phase gate:** All 8 containers show `healthy` before closing phase

### Wave 0 Gaps

None — this is an infrastructure phase with no test files to create. Verification is performed by reading Docker health status.

---

## Sources

### Primary (HIGH confidence)
- `twake_db/docker-compose.yml` — all health check configurations read directly
- `wrapper.sh` — `wait_for_repo_health()` logic read directly (lines 46-86)
- `twake_db/compose-wrapper.sh` — LDAP template generation logic read directly
- `twake_db/ldap/bootstrap/users.ldif.template` — LDAP bootstrap content verified
- `twake_db/rabbitmq/entrypoint.sh` — RabbitMQ init sequence read directly
- `.planning/phases/03-database-layer/03-CONTEXT.md` — locked decisions

### Secondary (MEDIUM confidence)
- `README.md` — current deployment instructions read directly; confirmed mismatch between Step 1 and correct `wrapper.sh` command

### Tertiary (LOW confidence)
- MongoDB `mongosh --eval` quote behavior — inferred from JavaScript semantics; should be verified empirically during execution

---

## Metadata

**Confidence breakdown:**
- Service inventory: HIGH — read directly from docker-compose.yml
- Health check timing: HIGH — all values read directly from docker-compose.yml
- Cassandra timing conflict: HIGH — arithmetic from actual values in wrapper.sh and compose file
- MongoDB quoting issue: MEDIUM — code analysis; actual mongosh behavior needs empirical verification
- RabbitMQ race condition: MEDIUM — inferred from entrypoint logic; may not manifest in practice
- README mismatch: HIGH — read directly from README.md and wrapper.sh

**Research date:** 2026-03-20
**Valid until:** Stable (configuration files only change when intentionally edited)
