# Phase 5: Core Applications - Research

**Researched:** 2026-03-22
**Domain:** Docker Compose — Meet (LiveKit + Django), OnlyOffice Document Server, Calendar (7 services), LinShare skip path
**Confidence:** HIGH (all findings from direct code inspection of the actual repository files)

## Summary

Phase 5 deploys three applications (OnlyOffice, Meet, Calendar) in wrapper.sh START_ORDER, skips LinShare with a documented skip path, and verifies each UI is reachable at its HTTPS URL. This is a "run it and fix it" phase following the same pattern as Phases 3 and 4.

Direct inspection reveals several concrete issues that will likely surface during deployment. The most important are: (1) the README currently has the wrong deployment order and the wrong command for OnlyOffice (uses `docker compose` directly instead of a compose-wrapper.sh that doesn't yet exist), (2) meet_app uses `LIVEKIT_API_URL: http://localhost:7880` which is ambiguous in a container context and worth investigating during execution, (3) calendar_app's compose-wrapper.sh has a CA trust import step that runs after containers start — this adds post-start complexity. The main artifact to create is `onlyoffice_app/compose-wrapper.sh` (minimal pass-through, matches the pattern of every other service).

**Primary recommendation:** Create onlyoffice_app/compose-wrapper.sh, rewrite README Steps 3-6 in the correct order (onlyoffice → meet → calendar, with LinShare as skip note), execute each app independently and verify its UI, fix any blockers before moving to the next app.

---

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions
- Skip LinShare entirely — no access to Linagora private registry
- Document the skip clearly in README with explanation that LinShare requires registry credentials
- The other 3 apps work independently of LinShare
- DEPLOY-04 (LinShare) is satisfied by documenting the skip path
- Follow wrapper.sh START_ORDER: onlyoffice → meet → calendar
- Align the README steps to match this order (currently README has a different order)
- LinShare step becomes a "skip or deploy" note between the other steps
- Create a `compose-wrapper.sh` for onlyoffice_app to match the pattern of all other services
- This makes the deployment consistent: every service uses `./compose-wrapper.sh up -d`
- The wrapper can be minimal (just pass-through to docker compose with env-file)
- Page d'accueil suffit — verify HTTP 200 and page displays in browser
- Expected URLs:
  - `https://meet.twake.local` — Meet video conferencing UI
  - `https://onlyoffice.twake.local` — OnlyOffice document editor
  - `https://calendar.twake.local` — Calendar app
- No functional testing (create meeting, upload file, etc.) at this stage

### Claude's Discretion
- Exact compose-wrapper.sh content for OnlyOffice
- Whether meet_app port 7880 needs port conflict check in README
- Exact README step numbering after reordering
- Whether to add health checks to services that lack them

### Deferred Ideas (OUT OF SCOPE)
- LinShare deployment with registry access — requires Linagora credentials, deferred indefinitely
- Functional testing of apps (create meeting, edit document, etc.) — out of scope for deployment audit
- Adding linshare_app to wrapper.sh START_ORDER — Phase 6 or Phase 7
</user_constraints>

---

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|-----------------|
| DEPLOY-03 | Meet application starts and is accessible following only README instructions | meet_app has compose-wrapper.sh already. Builds 2 custom images (livekit + backend). Depends on postgres (visio DB), valkey, and twake_auth OIDC. LIVEKIT_API_URL uses localhost:7880 — needs investigation at runtime. Verification: `https://meet.twake.local`. |
| DEPLOY-04 | LinShare application starts and is accessible following only README instructions | Satisfied by documenting the skip path. linshare_app uses 4 private registry images from docker-registry.linagora.com:5000. README step must clearly document the skip with explanation. |
| DEPLOY-05 | OnlyOffice application starts and is accessible following only README instructions | onlyoffice_app needs compose-wrapper.sh created. 2 services: documentserver (uses root-ca certs, HTTPS on 443 via insecure-transport) + patcher (runs patch-onlyoffice.sh, restart: no). Depends on postgres (onlyoffice DB) and rabbitmq. Verification: `https://onlyoffice.twake.local`. |
| DEPLOY-06 | Calendar application starts and is accessible following only README instructions | calendar_app has complex compose-wrapper.sh: 5 envsubst calls + Java CA trust import + container restart. 7 services total. sabre_dav has no healthcheck (wrapper.sh will skip it). Verification: `https://calendar.twake.local`. |
</phase_requirements>

---

## Standard Stack

This phase has no library choices to make. The stack is fixed by the existing files.

### OnlyOffice App (2 services)

| Service | Image | Purpose | Health Check |
|---------|-------|---------|--------------|
| onlyoffice-documentserver | onlyoffice/documentserver:8.0.1 | Document editor, HTTPS on port 443 | `curl -f http://localhost:8000/info/info.json` — start_period: 60s, interval: 30s, retries: 5 |
| patcher-onlyoffice | docker:26-cli | Runs patch-onlyoffice.sh post-start, then exits | none (restart: no) |

**OnlyOffice dependencies from twake_db:**
- PostgreSQL: user `onlyoffice`, database `onlyoffice` — pre-created by `twake_db/postgres/init-db-postgres/02-openssl.sql`
- RabbitMQ: `amqp://guest:guest@rabbitmq` — default credentials, container_name matches

**OnlyOffice SSL setup:** Mounts `../twake_auth/traefik/ssl/root-ca.pem` and `root-ca.key` as its SSL cert/key. Traefik reaches it via `insecure-transport` (`insecureSkipVerify = true` in `twake_auth/traefik/config/dynamic.toml`). This pattern is intentional — OnlyOffice serves HTTPS internally, Traefik proxies to it without cert validation.

**Patcher behavior:** `patcher-onlyoffice` runs `scripts/entrypoint.sh` → waits for Docker API → waits for `onlyoffice-documentserver` container running → runs `patch-onlyoffice.sh`. The patch installs `jq`, modifies `/etc/onlyoffice/documentserver/local.json` (disables browser token, allows private IPs), runs `supervisorctl restart all`, and calls `documentserver-update-securelink.sh`. Container exits after patching (`restart: no`). `wrapper.sh` skips it in health waiting (the `patcher-*` skip logic in `wait_for_repo_health`).

### Meet App (3 services — but frontend is the 3rd)

| Service | Image | Purpose | Health Check |
|---------|-------|---------|--------------|
| livekit (visio-livekit) | Built from Dockerfile.livekit (livekit/livekit-server:v1.8.3 + curl) | Video/audio server, ports 7880+7881 on host | `curl -f http://127.0.0.1:7880/` — interval: 10s, retries: 5 |
| backend (visio-backend) | Built from Dockerfile (ghcr.io/cozy/meet-backend:0.0.1 + pip packages) | Django API, depends on livekit healthy | `curl -f http://localhost:8000/api/v1.0/` — interval: 10s, retries: 3 |
| frontend (visio-frontend) | ghcr.io/cozy/meet-frontend:0.0.1 | Nginx serving React app, depends on backend healthy | none |

**Meet dependencies from twake_db:**
- PostgreSQL: user `visio`, database `meet` — pre-created by `twake_db/postgres/init-db-postgres/00-meet.sql`
- Valkey: `redis://:valkeypass@valkey:6379/1` — container_name is `visio-valkey` but service name `valkey` is the DNS alias on twake-network

**Meet compose-wrapper.sh:** Already exists. Generates `config/nginx.conf` from `config/nginx.conf.template` (substitutes `$BASE_DOMAIN`). Then runs `sudo docker compose --env-file ../.env "$@"`.

**Meet build:** Requires pulling base images from ghcr.io and Docker Hub + running `pip install` during build. First build will take several minutes. Subsequent builds are cached.

**LIVEKIT_API_URL issue (flag for execution):** `LIVEKIT_API_URL: http://localhost:7880` is set in the backend container environment. In Docker, `localhost` inside a container refers to that container itself, not the host or another container. However, port 7880 IS bound to the host. This means the backend cannot reach livekit via `localhost:7880` — it should use `http://livekit:7880` (service DNS name) or `http://visio-livekit:7880` (container name). This is likely a pre-existing bug that surfaces when the backend actually calls the LiveKit API. Flag for investigation during execution.

**Port 7880 and 7881 host binding:** LiveKit binds 7880 (HTTP/WS) and 7881 (TCP/UDP RTC) to the host. These are uncommon ports; unlikely to conflict. README should mention to check if needed, but a dedicated note is discretionary.

### Calendar App (7 services)

| Service | Image | Purpose | Health Check |
|---------|-------|---------|--------------|
| sabre_dav | linagora/esn-sabre:sabre-4_7_0-09-01-2026 | CalDAV/CardDAV server | none (wrapper.sh skips it) |
| tcalendar-side-service | linagora/twake-calendar-side-service:branch-master | Java backend, depends on sabre_dav | `curl -f http://localhost:8000/healthcheck` — start_period: 60s, interval: 30s, retries: 5 |
| tcalendar-frontend | linagora/twake-calendar-web:branch-master | New calendar UI | none |
| fe-calendar | linagora/esn-frontend-calendar:govmu-02 | Legacy calendar UI at calendar.twake.local | none |
| fe-excal | linagora/esn-frontend-calendar-public:main | Public calendar at excal.twake.local | none |
| fe-contacts | linagora/esn-frontend-contacts:17-01-2025 | Contacts UI | none |
| fe-account | linagora/esn-frontend-account:main | Account UI | none |

**Calendar dependencies from twake_db:**
- MongoDB: `mongodb://mongoroot:password@mongodb:27017/esn_docker` — container_name matches
- RabbitMQ: `rabbitmq:5672` guest/guest — container_name matches

**Calendar compose-wrapper.sh (most complex):**
1. Sources `../.env`
2. Runs 5 `envsubst` calls generating: `conf-side-service/configuration.properties`, `frontend/account/openpaas.js`, `frontend/calendar/openpaas.js`, `frontend/contacts/openpaas.js`, `frontend/env.js`
3. Checks all 5 files were created
4. Runs `sudo docker compose --env-file ../.env "$@"`
5. After compose up: waits for `tcalendar-side-service` container to be running
6. Imports Twake root CA into the Java keystore inside the container (`keytool -importcert`)
7. Restarts `tcalendar-side-service` to apply the CA trust

**CA trust import:** The calendar side-service is a Java service that makes HTTPS calls to `auth.twake.local` (OIDC) and `sabre-dav.twake.local`. Without trusting the self-signed CA, these HTTPS calls would fail with certificate errors. The `keytool` import + restart is the correct fix.

**Verification URL:** `https://calendar.twake.local` serves `fe-calendar` (esn-frontend-calendar). `https://calendar-ng.twake.local` serves `tcalendar-frontend` (the newer twake-calendar-web). The CONTEXT.md specifies `https://calendar.twake.local` as the verification URL.

**sabre_dav has no healthcheck:** `wrapper.sh`'s `wait_for_repo_health` skips containers without a healthcheck (it checks `{{if .State.Health}}`). sabre_dav will be skipped. `tcalendar-side-service` depends on it with no condition, meaning it starts immediately after sabre_dav starts (not after it's ready). This could cause side-service startup failures if sabre_dav is slow.

---

## Architecture Patterns

### Established Pattern: compose-wrapper.sh

Every service except onlyoffice_app currently has a `compose-wrapper.sh`. The wrapper.sh orchestrator checks for this file and uses it if present; falls back to `docker compose --env-file ../.env` otherwise.

The minimal pattern (from meet_app):
```bash
#!/bin/bash
set -e
ACTION="$1"
set -a
source ../.env
set +a
if [ "$ACTION" = "up" ]; then
  # envsubst template processing here (if any)
  true
fi
sudo docker compose --env-file ../.env "$@"
```

OnlyOffice has no templates to process — its `compose-wrapper.sh` can be minimal (source env + pass through).

### Recommended Project Structure

```
onlyoffice_app/
├── compose-wrapper.sh   # TO CREATE — minimal pass-through
├── docker-compose.yml   # existing
└── scripts/             # existing
    ├── entrypoint.sh
    └── patch-onlyoffice.sh
```

### Anti-Patterns to Avoid

- **Using `cd app && ./wrapper up && cd ..` in README:** README currently uses `cd` pattern. This is fragile. Prior phases rewrote to `./wrapper.sh up -d appname` pattern. However, CONTEXT.md discretion allows flexibility on exact README formatting — `./wrapper.sh up -d onlyoffice_app` is the cleanest option.
- **Starting all 3 apps at once before verifying:** Each app must be started and verified individually before the next. Dependencies compound — a Calendar failure is harder to debug if Meet is also broken.
- **Stopping existing containers to fix issues:** Never stop twake_db or twake_auth. Fix config/scripts, then restart only the failing app.

---

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| OnlyOffice wrapper script | Custom multi-step wrapper | Copy meet_app/compose-wrapper.sh pattern (minimal) | No templates needed for OnlyOffice — pass-through is sufficient |
| CA trust in containers | Custom cert injection scripts | calendar_app's existing `keytool` pattern already solves this | Already correct, just needs execution |

---

## Common Pitfalls

### Pitfall 1: OnlyOffice README command is wrong
**What goes wrong:** README Step 5 uses `docker compose --env-file ../.env up -d` (direct), not `./compose-wrapper.sh up -d`. Once we create the wrapper, the README must use it.
**Why it happens:** compose-wrapper.sh didn't exist when the README was written.
**How to avoid:** Create wrapper first, then update README to use `./wrapper.sh up -d onlyoffice_app`.
**Warning signs:** If the README still shows the raw `docker compose` command — fix it before executing.

### Pitfall 2: README deployment order does not match wrapper.sh START_ORDER
**What goes wrong:** README currently lists: Meet (Step 3) → LinShare (Step 4) → OnlyOffice (Step 5) → Calendar (Step 6). wrapper.sh START_ORDER is: onlyoffice_app → meet_app → calendar_app.
**Why it happens:** README was written independently from wrapper.sh.
**How to avoid:** Rewrite steps to match: OnlyOffice → Meet → Calendar (with LinShare as a skip note between OnlyOffice and Meet, or between Meet and Calendar).
**Warning signs:** Any deviation between README step order and START_ORDER causes confusion for newcomers following both.

### Pitfall 3: Meet build time surprises
**What goes wrong:** meet_app builds 2 Docker images from scratch on first run. This can take 3-10 minutes depending on network speed and Docker cache state. The `wrapper.sh` health wait (80 × 3s = 240s) may expire before the build completes.
**Why it happens:** Build time is not bounded by the health-check timeout; the wait only starts after containers start.
**How to avoid:** Document expected wait time in README. If the health timeout fails, it's not a real error — run again (second run uses cache). Consider whether to add `--build` note to README command.
**Warning signs:** `./wrapper.sh up -d meet_app` exits with timeout before containers even appear in `docker ps`.

### Pitfall 4: LIVEKIT_API_URL uses localhost (potential runtime bug)
**What goes wrong:** `LIVEKIT_API_URL: http://localhost:7880` in the backend container will resolve to the container's own loopback, not the livekit container.
**Why it happens:** Config was likely written from a non-containerized context or relies on a behavior that doesn't hold in Docker.
**How to avoid:** Test the meet API endpoint after startup: `curl https://meet.twake.local/api/v1.0/`. If it returns errors related to LiveKit connection, fix to `http://livekit:7880` (service DNS name in docker-compose).
**Warning signs:** Backend becomes healthy but meet UI shows errors creating/joining rooms.

### Pitfall 5: Calendar's sabre_dav has no healthcheck — side-service may race
**What goes wrong:** `tcalendar-side-service` starts immediately after `sabre_dav` (no `condition: service_healthy` in depends_on). If sabre_dav takes time to initialize, side-service may fail to connect and crash.
**Why it happens:** sabre_dav has no healthcheck defined, so no health condition can be set.
**How to avoid:** If side-service fails on first start, check logs. It has `restart: unless-stopped` so it will retry. Wait for it to stabilize. Adding a healthcheck to sabre_dav is an option (Claude's discretion).
**Warning signs:** `tcalendar-side-service` shows `unhealthy` or keeps restarting while sabre_dav logs show it's still initializing.

### Pitfall 6: Calendar's compose-wrapper.sh CA import timing
**What goes wrong:** The wrapper script waits for `tcalendar-side-service` to have `Status == running` (not `healthy`). The keytool import then runs. But wrapper.sh's `wait_for_repo_health` is also running concurrently and waits for `tcalendar-side-service` to become healthy. The CA import needs to complete and the container needs to restart before the health check passes.
**Why it happens:** The wrapper's post-start logic (keytool + restart) runs after compose up completes but wrapper.sh is concurrently waiting for health.
**How to avoid:** This is the existing design — it should work because the side-service container restarts after CA import, and wrapper.sh health wait gives it time. Watch the calendar compose-wrapper.sh output for the "Restarting tcalendar-side-service" message.
**Warning signs:** wrapper.sh times out on `tcalendar-side-service` health — check if CA import ran successfully.

---

## Code Examples

### OnlyOffice compose-wrapper.sh (to create)

Minimal pass-through — no templates to process for OnlyOffice:

```bash
#!/bin/bash
# compose-wrapper.sh
set -e

ACTION="$1"

# Load environment variables
set -a
source ../.env
set +a

# Pass all arguments to docker compose
sudo docker compose --env-file ../.env "$@"
```

File location: `onlyoffice_app/compose-wrapper.sh` (must be executable: `chmod +x`)

### README deployment order correction (Step 3-6 rewrite)

Current order: Meet → LinShare → OnlyOffice → Calendar
Correct order per START_ORDER: OnlyOffice → Meet → (LinShare skip note) → Calendar

New step structure:
```
#### Step 3: Start OnlyOffice Application
./wrapper.sh up -d onlyoffice_app
Verify: https://onlyoffice.twake.local

#### Step 4: Start Meet Application
./wrapper.sh up -d meet_app
Verify: https://meet.twake.local

#### Step 5: LinShare Application (Skip — private registry)
[skip note with explanation]

#### Step 6: Start Calendar Application
./wrapper.sh up -d calendar_app
Verify: https://calendar.twake.local
```

### Verification commands per app

```bash
# OnlyOffice — check container health then browser
sudo docker compose -f onlyoffice_app/docker-compose.yml ps
# Expected: onlyoffice-documentserver healthy, patcher-onlyoffice exited(0)
# Browser: https://onlyoffice.twake.local

# Meet — check containers then browser
sudo docker compose -f meet_app/docker-compose.yml ps
# Expected: visio-livekit healthy, visio-backend healthy, visio-frontend running
# Browser: https://meet.twake.local

# Calendar — check containers then browser
sudo docker compose -f calendar_app/docker-compose.yml ps
# Expected: tcalendar-side-service healthy, all others running
# Browser: https://calendar.twake.local
```

---

## State of the Art

| Old Approach | Current Approach | Impact |
|--------------|------------------|--------|
| `cd app && docker compose --env-file ../.env up -d && cd ..` (README Step 5) | `./wrapper.sh up -d onlyoffice_app` (after creating compose-wrapper.sh) | Consistent with all other steps |
| README order: Meet → LinShare → OnlyOffice → Calendar | Correct: OnlyOffice → Meet → [LinShare skip] → Calendar | Matches START_ORDER |
| No LinShare documentation for external users | Clear skip path with explanation | DEPLOY-04 satisfied |

---

## Open Questions

1. **LIVEKIT_API_URL: http://localhost:7880 — will this cause runtime failures?**
   - What we know: In Docker, `localhost` inside a container resolves to the container itself, not the host or another container. Port 7880 IS bound to the host, but backend can't reach it via localhost.
   - What's unclear: Whether the Django-meet application actually calls this URL at request time (lazy) or at startup. If only called when creating rooms, the UI may load fine but room creation would fail.
   - Recommendation: Check `https://meet.twake.local/api/v1.0/` response. If the API works, the URL may not be called at startup. If rooms fail to create, fix to `http://livekit:7880`.

2. **sabre_dav healthcheck — should we add one?**
   - What we know: sabre_dav has no healthcheck. tcalendar-side-service depends on it with no condition. wrapper.sh skips containers without healthchecks.
   - What's unclear: How long sabre_dav takes to be ready to accept connections.
   - Recommendation: Run first, observe. If side-service crashes due to sabre_dav not being ready, add a simple `curl -f http://localhost:80/` healthcheck to sabre_dav (Claude's discretion).

3. **OnlyOffice patcher restart timing with wrapper.sh health wait**
   - What we know: Patcher runs after onlyoffice-documentserver is running, then does `supervisorctl restart all` inside the container. This restarts OnlyOffice services internally.
   - What's unclear: Whether the internal supervisorctl restart affects the outer Docker healthcheck (it probes `localhost:8000/info/info.json`). If the restart temporarily brings 8000 down, the healthcheck might fail.
   - Recommendation: Monitor healthcheck status during patcher execution. If it fails, the container has `retries: 5` at 30s intervals — it should recover.

---

## Validation Architecture

### Test Framework

| Property | Value |
|----------|-------|
| Framework | None — this is an infrastructure/deployment phase |
| Config file | N/A |
| Quick run command | `sudo docker compose -f {app}/docker-compose.yml ps` |
| Full suite command | `curl -k https://{app}.twake.local` for each app |

### Phase Requirements → Test Map

| Req ID | Behavior | Test Type | Automated Command | File Exists? |
|--------|----------|-----------|-------------------|-------------|
| DEPLOY-03 | Meet UI accessible at https://meet.twake.local | smoke | `curl -sk https://meet.twake.local -o /dev/null -w "%{http_code}"` → 200 | N/A — manual browser verify |
| DEPLOY-04 | LinShare skip path documented in README | manual | Read README Step 5 — verify skip note present | N/A |
| DEPLOY-05 | OnlyOffice UI accessible at https://onlyoffice.twake.local | smoke | `curl -sk https://onlyoffice.twake.local -o /dev/null -w "%{http_code}"` → 200 | N/A — manual browser verify |
| DEPLOY-06 | Calendar UI accessible at https://calendar.twake.local | smoke | `curl -sk https://calendar.twake.local -o /dev/null -w "%{http_code}"` → 200 | N/A — manual browser verify |

### Sampling Rate
- **Per task commit:** `sudo docker compose -f {app}/docker-compose.yml ps` (confirm healthy)
- **Per wave merge:** All 3 `curl` smoke checks above
- **Phase gate:** All 3 URLs return 200 and display a page before `/gsd:verify-work`

### Wave 0 Gaps
None — this is an infrastructure deployment phase with no test files to create. Verification is done via `docker compose ps` and browser smoke checks.

---

## Sources

### Primary (HIGH confidence)
- Direct file inspection: `meet_app/docker-compose.yml`, `meet_app/compose-wrapper.sh`, `meet_app/config/nginx.conf.template`, `meet_app/config/livekit.yaml`, `meet_app/Dockerfile`, `meet_app/Dockerfile.livekit`
- Direct file inspection: `onlyoffice_app/docker-compose.yml`, `onlyoffice_app/scripts/entrypoint.sh`, `onlyoffice_app/scripts/patch-onlyoffice.sh`
- Direct file inspection: `calendar_app/docker-compose.yml`, `calendar_app/compose-wrapper.sh`, `calendar_app/conf-side-service/configuration.properties.template`, `calendar_app/frontend/calendar/openpaas.js.template`
- Direct file inspection: `wrapper.sh` (START_ORDER, wait_for_repo_health, patcher skip logic)
- Direct file inspection: `twake_auth/traefik/config/dynamic.toml` (insecure-transport, traefik.toml entrypoints)
- Direct file inspection: `twake_db/postgres/init-db-postgres/` (visio DB, onlyoffice DB pre-created)
- Direct file inspection: `twake_db/docker-compose.yml` (rabbitmq guest/guest, valkey container_name)
- Direct file inspection: `README.md` (current step order, current OnlyOffice command)

### Secondary (MEDIUM confidence)
- Phase 3 and Phase 4 RESEARCH.md — established patterns for fix-then-retry, newbie rule, README update conventions

### Tertiary (LOW confidence)
- Docker Compose v2 external network DNS behavior (service name as alias) — based on Docker documentation knowledge, not verified against a live Docker instance in this repo

---

## Metadata

**Confidence breakdown:**
- Application file inventory: HIGH — direct inspection of all files
- Dependency mapping (DB/MQ): HIGH — direct inspection of postgres init scripts and twake_db compose
- Potential bugs (LIVEKIT_API_URL, sabre_dav race): MEDIUM-HIGH — code analysis, not confirmed by execution
- Traefik routing without explicit entrypoints: MEDIUM — based on Traefik behavior knowledge
- Docker DNS alias behavior: MEDIUM — standard Docker Compose behavior, not confirmed live

**Research date:** 2026-03-22
**Valid until:** Until deployment is executed (this is code-based research — valid until code changes)
