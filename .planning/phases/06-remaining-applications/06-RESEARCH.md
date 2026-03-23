# Phase 6: Remaining Applications - Research

**Researched:** 2026-03-23
**Domain:** Docker Compose multi-service deployment — TMail, Cozy Stack, Chat
**Confidence:** HIGH — all findings from direct source code inspection

---

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions
- **Chat -it bug fix:** Replace `docker exec -it` with `docker exec -i` at line 52 of `chat_app/compose-wrapper.sh`. This fix MUST be highlighted in the project bilan (Phase 7) as a notable code modification.
- **Chat build documentation:** Chat builds 2 images (tom, fed) on first run — document expected build time (5-15 min) in README.
- **Cozy iframes:** CA trust was done in Phase 2 (browser-only, Chrome + Firefox). Claude evaluates which iframes are testable based on running services. Iframes for services not deployed (LinShare) will be blank — expected behavior, document it.
- **wrapper.sh completeness:** Fix linshare_app in START_ORDER per success criteria #4, even though LinShare is skipped.

### Claude's Discretion
- Whether to fix wrapper.sh START_ORDER (add linshare_app) even though LinShare is skipped
- Which Cozy iframes to test (depends on which services are running)
- How to handle tmail_app if OpenSearch is too heavy for the machine
- README step formatting for Steps 7-9

### Deferred Ideas (OUT OF SCOPE)
None — discussion stayed within phase scope
</user_constraints>

---

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|-----------------|
| DEPLOY-07 | TMail application starts and is accessible following only README instructions | wrapper.sh pattern established; tmail_app compose has 4 services with full healthchecks; compose-wrapper.sh does envsubst for 6 config files; sudo bypass pattern from Phase 5 applies |
| DEPLOY-08 | Cozy Stack starts and is accessible following only README instructions | cozy_stack has 2 services (cozy-stack + patcher-cozy); patcher-cozy runs Docker-in-Docker via socket; depends on Docker API being accessible; creates 3 Cozy instances (user1/2/3) |
| DEPLOY-09 | Chat application starts and is accessible following only README instructions | chat_app has 7 services total; 2 require local Docker builds (tom, fed); known -it bug at line 52 must be patched before startup |
| DEPLOY-10 | Full stack runs together without port conflicts or resource exhaustion | wrapper.sh START_ORDER missing linshare_app; all 9 service groups must be verifiable simultaneously; OpenSearch ram requirement (vm.max_map_count) already documented in Phase 1 |
</phase_requirements>

---

## Summary

Phase 6 deploys the three remaining application groups — TMail, Cozy Stack, and Chat — and verifies the complete stack runs together. All three apps follow the same compose-wrapper.sh pattern established in earlier phases, but each has a distinct complication: TMail depends on OpenSearch (heavy RAM, requires vm.max_map_count=262144 already documented in Phase 1 prerequisites) and has 6 config files to template; Cozy Stack has a patcher-cozy sidecar that runs Docker commands inside a container via the Docker socket (it accesses the socket directly, not through the docker-socket-proxy); Chat has a known line 52 `-it` bug that breaks the wrapper under set -e and requires two local Docker image builds (5-15 minutes first run).

All three compose-wrappers use `sudo docker compose` — but the executor is in the docker group and bypasses sudo identically to Phase 5's established pattern (use direct `docker compose` commands). The wrapper.sh orchestrator is missing `linshare_app` from both REPOS and START_ORDER; fixing this is a success criterion even though LinShare remains optional/skipped.

**Primary recommendation:** Fix the -it bug first, then deploy in order (TMail → Cozy → Chat) using `./wrapper.sh up -d <app>`, documenting each step's wait time and verification URL. Fix wrapper.sh START_ORDER as a code-only change (no deployment impact).

---

## Standard Stack

### Core Components

| Component | Version/Image | Purpose | Notes |
|-----------|--------------|---------|-------|
| TMail backend | `linagora/tmail-backend:distributed-1.0.13` | JMAP email server | 2GB JVM heap; depends on Cassandra (already in twake_db) + OpenSearch |
| OpenSearch | `opensearchproject/opensearch:2.18.0` | Search/indexing for TMail | JVM 512m-768m; requires vm.max_map_count=262144; disk watermarks relaxed to 99/100% |
| TMail web | `linagora/tmail-web:v0.23.0` | Email frontend (Nginx) | Served via Traefik at `mail.<BASE_DOMAIN>` |
| phpLDAPadmin | `osixia/phpldapadmin:0.9.0` | LDAP management UI | No Traefik label — internal tool only |
| Cozy Stack | `cozy/cozy-stack:1.6.44` | Personal cloud (linux/amd64) | CouchDB already running in twake_db; mounts root-ca.crt for CA trust |
| patcher-cozy | `docker:26-cli` | Creates Cozy instances + installs apps | Mounts /var/run/docker.sock; restart: "no" (runs once) |
| Synapse | `matrixdotorg/synapse:v1.119.0` | Matrix homeserver | Runs as root; runs update-ca-certificates in entrypoint; PostgreSQL backend |
| tom | local build (Dockerfile) | Twake server for Matrix | TypeScript monorepo; first build 5-15 min |
| fed | local build (packages/federated-identity-service/Dockerfile) | Federated identity | Depends on tom starting |
| chat (frontend) | `linagora/twake-web` | Chat web UI (Nginx) | Served at `chat.<BASE_DOMAIN>` |

### Service Dependencies (Startup Order Within Phase)

```
twake_db (Cassandra, PostgreSQL, CouchDB) — already running
twake_auth (LemonLDAP, Traefik) — already running
  → tmail_app: OpenSearch (healthcheck) → tmail-backend (healthcheck) → tmail-web
  → cozy_stack: cozy-stack (healthcheck) → patcher-cozy (once)
  → chat_app: synapse-init → synapse → tom → fed, chat (no healthcheck on tom/fed/chat)
```

---

## Architecture Patterns

### Established Pattern (Carry Forward from Prior Phases)

All three apps follow the pattern locked in earlier phases:

```bash
./wrapper.sh up -d <app_name>
```

The wrapper:
1. Calls the app's `compose-wrapper.sh` with the same action + flags
2. `compose-wrapper.sh` does envsubst on templates (on `up` only)
3. Calls `sudo docker compose --env-file ../.env "$@"`
4. wrapper.sh waits for all containers with healthchecks to reach `healthy`

**Executor bypass:** compose-wrappers call `sudo docker compose`. Since executor is in the docker group, use `docker compose` directly if running compose-wrapper.sh individually. `./wrapper.sh` handles this transparently.

### Template Files Generated per App

**tmail_app** (6 files via envsubst):
- `config/smtpserver.xml` from `smtpserver.xml.template` — `$BASE_DOMAIN`
- `config/usersrepository.xml` from `usersrepository.xml.template` — `$BASE_DOMAIN $LDAP_BASE_DN`
- `config/domainlist.xml` from `domainlist.xml.template` — `$BASE_DOMAIN`
- `config/jmap.properties` from `jmap.properties.template` — `$BASE_DOMAIN`
- `config/mailetcontainer.xml` from `mailetcontainer.xml.template` — `$BASE_DOMAIN`
- `tmail-web-conf/.env` from `tmail-web-conf/.env.template` — `$BASE_DOMAIN`

**cozy_stack** (1 file via envsubst):
- `config/cozy.yaml` from `config/cozy.yaml.template` — `$BASE_DOMAIN`

**chat_app** (5 files via envsubst):
- `synapse/.env` from `synapse/.env.template` — `$BASE_DOMAIN $LDAP_BASE_DN`
- `synapse/homeserver-postgres.yaml` from `.yaml.template` — `$BASE_DOMAIN $LDAP_BASE_DN`
- `synapse/wellknownclient.conf` from `.conf.template` — `$BASE_DOMAIN`
- `synapse/wellknownserver.conf` from `.conf.template` — `$BASE_DOMAIN`
- `chat/config.json` from `chat/config.json.template` — `$BASE_DOMAIN`

### Cozy Patcher Architecture

`patcher-cozy` is a `docker:26-cli` container that:
1. Mounts `/var/run/docker.sock` directly (bypasses docker-socket-proxy)
2. Waits for Docker API, then for `cozyt` container to be running
3. Runs `patch-cozy.sh` — creates 3 Cozy instances (user1/user2/user3) with `cozy-stack instances add`
4. Installs apps: `home,drive,notes,settings,dataproxy` (base) + `mail,linshare,chat,calendar,meet,calendar-v2,contacts` (from ENABLE_APPS env)
5. Sets OIDC IDs (`instances modify --oidc_id`)
6. Runs `add-shortcut.sh` — creates home screen shortcuts for enabled apps
7. `restart: "no"` — exits after completion (expected: `Exited (0)`)

**Key detail in patch-cozy.sh line 41:** `EXISTING_INSTANCES=$($COZY_STACKs instances ls ...)` — there is a typo: `$COZY_STACKs` (with trailing `s`) instead of `$COZY_STACK`. This heredoc is injected into the container via `docker exec -i`. If this typo causes a failure, the patcher will exit non-zero but `set -e` may not propagate back cleanly since it's in a heredoc subprocess. Worth monitoring.

### Chat Build Architecture

`chat_app` contains a TypeScript monorepo with Lerna/NX:
- `tom` image built from `Dockerfile` at `chat_app/` root
- `fed` image built from `packages/federated-identity-service/Dockerfile`
- Both use `image: tom` / `image: fed` with `build:` context — Docker builds if image not present
- First build downloads Node.js deps, compiles TypeScript: **5-15 minutes**
- Subsequent runs use Docker layer cache: seconds

### Traefik Routing for Phase 6

**TMail routes** (all on `jmap.<BASE_DOMAIN>`):
- Priority 1000: OIDC discovery → redirected to LemonLDAP
- Priority 400: WebFinger with OpenID query → LemonLDAP
- Priority 500: `/.well-known/jmap` → tmail-jmap service (port 9081)
- Priority 300: `/jmap/*` → tmail-jmap (port 9081)
- Priority 200: WebFinger default → tmail-jmap
- Priority 1: Everything else → tmail-webadmin (port 8000)
- Frontend: `mail.<BASE_DOMAIN>` → tmail-web (Nginx)

**Cozy routes**: HostRegexp covering all `user1/2/3-*.<BASE_DOMAIN>` subdomains → cozy-stack:8080. Cozy's `extra_hosts` maps auth/user domains to `172.27.0.100` (Traefik static IP).

**Chat routes**:
- `matrix.<BASE_DOMAIN>` → synapse:8008
- `chat.<BASE_DOMAIN>` + `/_matrix` path → synapse (priority 100)
- `chat.<BASE_DOMAIN>` + `/_twake` path → tom:3000 (priority 100)
- `chat.<BASE_DOMAIN>` + `/web` → chat frontend:80
- Root redirect: `chat.<BASE_DOMAIN>/` → `/web/`
- `tom.<BASE_DOMAIN>` → tom:3000
- `fed.<BASE_DOMAIN>` → fed:3000

### Verification URLs per App

| App | URL | What to Check |
|-----|-----|---------------|
| TMail | `https://mail.<BASE_DOMAIN>` | Email web UI loads |
| TMail JMAP | `https://jmap.<BASE_DOMAIN>/.well-known/jmap` | Returns JMAP session JSON |
| Cozy | `https://user1.<BASE_DOMAIN>` | Cozy home loads (user1-home redirect) |
| Cozy | `https://user1-home.<BASE_DOMAIN>` | After Cozy login, home dashboard |
| Chat | `https://chat.<BASE_DOMAIN>/web/` | Chat web UI loads |
| Chat Matrix | `https://matrix.<BASE_DOMAIN>/_matrix/static/` | Synapse welcome page |

---

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Cozy instance creation | Custom API calls | `cozy-stack instances add` (via patcher) | Already scripted in `patch-cozy.sh` |
| Synapse CA trust | Manual cert copy | `update-ca-certificates` in entrypoint | Already wired in compose entrypoint |
| Config file generation | Inline sed | envsubst via compose-wrapper.sh | Already implemented for all 3 apps |
| Docker image builds | Manual `docker build` | `./wrapper.sh up -d chat_app` | Build context already defined in compose |

---

## Common Pitfalls

### Pitfall 1: chat_app compose-wrapper.sh exits on `-it` TTY error (KNOWN BUG — MUST FIX)

**What goes wrong:** Line 52 of `chat_app/compose-wrapper.sh` reads:
```bash
sudo docker exec -it chat_app-synapse-1 update-ca-certificates
```
The `-it` flags require an interactive TTY. In any script context (running via `./wrapper.sh`), no TTY is allocated. With `set -e` active, this kills the entire wrapper with "the input device is not a TTY". The Synapse containers are already running at this point — the CA cert update just doesn't run.

**Fix:** Replace `-it` with `-i` (line 52 only). The command doesn't need a TTY.
```bash
# Before (line 52):
sudo docker exec -it chat_app-synapse-1 update-ca-certificates
# After:
sudo docker exec -i chat_app-synapse-1 update-ca-certificates
```

**Warning:** Must fix BEFORE running `./wrapper.sh up -d chat_app`. If run without fixing, the wrapper exits mid-deployment.

### Pitfall 2: OpenSearch requires vm.max_map_count=262144

**What goes wrong:** OpenSearch 2.18.0 will fail with "max virtual memory areas vm.max_map_count [65530] is too low" on default Linux kernels. The container will exit immediately.

**Status:** Already documented in Phase 1 prerequisites README section. Verify it's set before deployment:
```bash
sysctl vm.max_map_count   # must show 262144
```

**If not set:**
```bash
sudo sysctl -w vm.max_map_count=262144
```

Note: tmail_app compose already relaxes disk watermarks (`cluster.routing.allocation.disk.watermark.low=99%`) so low disk space won't block indexing.

### Pitfall 3: tmail-backend healthcheck waits on opensearch health first

**What goes wrong:** `tmail-backend` has `depends_on: opensearch: condition: service_healthy`. OpenSearch healthcheck is `interval: 30s, retries: 5` (total 150s before unhealthy). The backend then has its own `interval: 60s, retries: 3` healthcheck. Total wait before wrapper.sh exits: potentially 5+ minutes.

**Healthcheck endpoint for tmail-backend:**
```
http://localhost:8000/healthcheck?check=IMAPHealthCheck&check=Cassandra%20backend&check=RabbitMQ%20backend&strict
```
Cassandra must be healthy in twake_db before TMail can pass its health check.

**How to avoid:** Ensure twake_db (with Cassandra) is healthy before starting tmail_app. Cassandra timing was validated in Phase 3 with max_attempts=80.

### Pitfall 4: patcher-cozy typo in patch-cozy.sh (potential silent failure)

**What goes wrong:** Line 41 in `cozy_stack/scripts/patch-cozy.sh` has `$COZY_STACKs` (extra `s`) instead of `$COZY_STACK`. This runs inside a heredoc injected into the container. If the variable is unset or wrong, `instances ls` may fail or return empty, causing all 3 Cozy instances to be created regardless (the check will always miss). Actual impact depends on shell behavior for undefined var.

**How to detect:** `patcher-cozy` logs show "Fetching existing instances..." followed by a shell error, OR instances are repeatedly created on restart.

**How to handle:** Monitor `docker logs patcher-cozy` after Cozy stack starts. If it exits non-zero, check logs for the typo. The fix is changing `$COZY_STACKs` to `$COZY_STACK` on that line. However — patcher-cozy is `restart: "no"` so it only runs once; if instances were created successfully the first time, this is harmless.

### Pitfall 5: Cozy iframes for undeployed services show blank panels

**What goes wrong:** Cozy embeds LinShare, TMail, and Chat in iframes. LinShare is skipped (no registry credentials). The iframe URL for LinShare (`https://linshare.<BASE_DOMAIN>`) returns no response. The Cozy home dashboard shows a blank panel for LinShare.

**This is expected behavior** — document it. TMail and Chat iframes should work once their respective stacks are running and the browser trusts the CA. CA trust was completed in Phase 2.

### Pitfall 6: wrapper.sh START_ORDER missing linshare_app

**What goes wrong:** `wrapper.sh` REPOS dict and START_ORDER/STOP_ORDER arrays do not include `linshare_app`. Running `./wrapper.sh up -d` completes successfully but silently skips LinShare. Success criteria requires this to be fixed.

**Fix (wrapper.sh):**

In REPOS dict, add:
```bash
["linshare_app"]="${BASE_DIR}/linshare_app"
```

In START_ORDER, insert after cozy_stack (before onlyoffice_app, to maintain a logical order):
```bash
START_ORDER=("twake_db" "twake_auth" "cozy_stack" "linshare_app" "onlyoffice_app" "meet_app" "calendar_app" "chat_app" "tmail_app")
```

In STOP_ORDER, insert linshare_app in reverse (after tmail_app, before chat_app):
```bash
STOP_ORDER=("tmail_app" "chat_app" "calendar_app" "meet_app" "onlyoffice_app" "linshare_app" "cozy_stack" "twake_auth" "twake_db")
```

**Note:** The linshare_app directory exists with its own compose-wrapper.sh. Adding it to REPOS/START_ORDER does not change deployment behavior for users without registry access — LinShare images still fail to pull for those users (and the README documents the skip path).

### Pitfall 7: Chat build image confusion

**What goes wrong:** `chat_app/docker-compose.yaml` uses `image: tom` and `image: fed` with `build:` contexts. If Docker has a stale cached image named `tom` or `fed` from a previous build (e.g., if source changed), `docker compose up` will use the stale image unless `--build` is passed.

**For this phase:** First-run on a clean environment will always build. No stale cache risk. Document the 5-15 minute build time prominently in README Step 9.

### Pitfall 8: Synapse container name assumption

**What goes wrong:** After `chat_app/compose-wrapper.sh` runs `docker compose up`, it executes:
```bash
sudo docker exec -i chat_app-synapse-1 update-ca-certificates
```
The container name `chat_app-synapse-1` is derived from: project name (`chat_app`) + service name (`synapse`) + replica index (`1`). The project name is the directory name when using `--env-file ../.env` without explicit `--project-name`. This is reliable as long as the compose is always run from `chat_app/`.

If wrapper.sh runs from a different working directory context, the project name could differ. In practice, wrapper.sh does `cd "$dir"` before calling compose-wrapper.sh, so this is consistent.

---

## Code Examples

### Exact Fix for chat_app/compose-wrapper.sh Line 52

```bash
# File: chat_app/compose-wrapper.sh
# Line 52 — current (BUG):
sudo docker exec -it chat_app-synapse-1 update-ca-certificates

# Line 52 — fixed:
sudo docker exec -i chat_app-synapse-1 update-ca-certificates
```

### wrapper.sh REPOS Dict — Fixed Entry

```bash
# Add to REPOS dict in wrapper.sh:
["linshare_app"]="${BASE_DIR}/linshare_app"
```

### README Step 7 Pattern (TMail)

```bash
# Step 7: Start TMail Application
./wrapper.sh up -d tmail_app
```

Verification: `https://mail.<BASE_DOMAIN>` shows the TMail web UI.

Expected wait: OpenSearch takes ~2 minutes to become healthy; tmail-backend checks Cassandra + RabbitMQ + IMAP health before passing. **Expected wait: 3-5 minutes.**

### README Step 8 Pattern (Cozy Stack)

```bash
# Step 8: Start Cozy Stack
./wrapper.sh up -d cozy_stack
```

Verification: `https://user1.<BASE_DOMAIN>` (redirects to `user1-home.<BASE_DOMAIN>` after login).

Expected: `cozyt` shows `healthy`; `patcher-cozy` shows `Exited (0)` after creating user instances.

### README Step 9 Pattern (Chat)

```bash
# Step 9: Start Chat Application
./wrapper.sh up -d chat_app
```

**First run builds two Docker images (tom and fed). Expected wait: 5-15 minutes on first run.** Subsequent runs use cache (~1 minute).

Verification: `https://chat.<BASE_DOMAIN>/web/` shows the Chat interface.

---

## State of the Art

| Old Approach (README Steps 7-9 as-is) | Current Approach (this phase) | Impact |
|---------------------------------------|------------------------------|--------|
| `cd tmail_app && ./compose-wrapper.sh up -d && cd ..` | `./wrapper.sh up -d tmail_app` | Consistent with Steps 1-6; wrapper handles health wait |
| `cd cozy_stack && ./compose-wrapper.sh up -d && cd ..` | `./wrapper.sh up -d cozy_stack` | Same |
| `cd chat_app && ./compose-wrapper.sh up -d && cd ..` | `./wrapper.sh up -d chat_app` | Same |
| No build time warning | Document 5-15 min build | Prevents newcomers from aborting |
| No verification URLs | Add verification URL per step | Matches pattern from Steps 2-6 |

**Deprecated in this phase:**
- The `cd && compose-wrapper.sh` pattern for Steps 7-9: superseded by `wrapper.sh` calls (already fixed in Steps 1-6, now fixing 7-9)

---

## Open Questions

1. **patcher-cozy typo at patch-cozy.sh:41**
   - What we know: `$COZY_STACKs` appears to be a typo for `$COZY_STACK`
   - What's unclear: Whether this variable is ever set in the heredoc context; if unset, bash may return empty string, meaning `EXISTING_INSTANCES` is always empty, and `create_instance` always runs (which is idempotent — the `instances add` call likely fails gracefully if instance exists)
   - Recommendation: Run the patcher, inspect logs. If it exits 0 and instances appear, leave it. If it exits non-zero, fix the typo.

2. **TMail RAM on this specific machine**
   - What we know: OpenSearch is configured at 512m-768m JVM; tmail-backend at 2000m JVM; Cassandra already running
   - What's unclear: Actual available RAM after Phases 1-5 have consumed their share
   - Recommendation: Monitor `free -h` after TMail starts. If OOMKills occur, the CONTEXT.md allows Claude to document the vm.max_map_count path (already done) and note resource exhaustion in the bilan.

3. **Cozy iframe testability**
   - What we know: mail (TMail) and chat (Chat) iframes should work; linshare iframe will be blank (skipped); calendar and meet iframes should work
   - What's unclear: Whether Cozy's OIDC integration with LemonLDAP for per-user login is fully functional without additional setup
   - Recommendation: Test `user1-home.<BASE_DOMAIN>` login flow after Cozy and Chat are running; document observed iframe states.

---

## Validation Architecture

### Test Framework

| Property | Value |
|----------|-------|
| Framework | Manual smoke testing (no automated test suite for Docker deployment) |
| Config file | N/A |
| Quick run command | `docker compose -f <app>/docker-compose.yml ps` |
| Full suite command | See Phase Gate below |

### Phase Requirements → Test Map

| Req ID | Behavior | Test Type | Automated Command | File Exists? |
|--------|----------|-----------|-------------------|-------------|
| DEPLOY-07 | TMail starts and is accessible | smoke | `curl -k https://mail.twake.local` | N/A — HTTP check |
| DEPLOY-07 | JMAP endpoint responds | smoke | `curl -k https://jmap.twake.local/.well-known/jmap` | N/A |
| DEPLOY-08 | Cozy Stack starts and user instances created | smoke | `docker logs patcher-cozy \| grep "Cozy patch completed"` | N/A |
| DEPLOY-08 | Cozy accessible | smoke | `curl -k -L https://user1.twake.local` returns 200 | N/A |
| DEPLOY-09 | Chat starts (post-build) | smoke | `docker compose -f chat_app/docker-compose.yaml ps` | N/A |
| DEPLOY-09 | Chat web UI accessible | smoke | `curl -k https://chat.twake.local/web/` returns 200 | N/A |
| DEPLOY-10 | All services running together | integration | `docker ps \| wc -l` shows expected container count | N/A |
| DEPLOY-10 | No restart loops | integration | `docker ps --filter status=restarting` returns empty | N/A |

### Sampling Rate

- **Per task commit:** `docker ps --filter status=restarting` (confirms no crash loops)
- **Per wave merge:** Full container count check + curl verification per app
- **Phase gate:** All verification URLs return HTTP 200, no containers in restarting state

### Wave 0 Gaps

None — this phase has no automated test infrastructure gap; testing is manual smoke-test against live services.

---

## Sources

### Primary (HIGH confidence)

- Direct inspection: `chat_app/compose-wrapper.sh` — confirmed `-it` bug at line 52
- Direct inspection: `wrapper.sh` — confirmed linshare_app missing from REPOS + START_ORDER
- Direct inspection: `tmail_app/docker-compose.yml` — service dependencies, healthcheck config
- Direct inspection: `cozy_stack/docker-compose.yml` — patcher-cozy architecture
- Direct inspection: `chat_app/docker-compose.yaml` — 7 services, 2 local builds
- Direct inspection: `cozy_stack/scripts/patch-cozy.sh` — patcher behavior, typo at line 41
- Direct inspection: `cozy_stack/scripts/entrypoint.sh` — patcher startup sequence
- Direct inspection: `.planning/research/PITFALLS.md` — pitfalls 7, 9, 10 directly applicable
- Direct inspection: `README.md` — current Steps 7-9 use old cd pattern (to be fixed)

### Secondary (MEDIUM confidence)

- Phase 5 accumulated context (STATE.md) — sudo bypass pattern confirmed working
- Phase 3 accumulated context (STATE.md) — Cassandra max_attempts=80 confirmed working
- Phase 2 accumulated context (STATE.md) — browser-only CA trust, Chrome + Firefox

### Tertiary (LOW confidence)

- patcher-cozy typo assessment — behavior when `$COZY_STACKs` is undefined in heredoc context is inferred from shell behavior, not tested

---

## Metadata

**Confidence breakdown:**
- Bug identification (chat -it, wrapper.sh linshare): HIGH — confirmed by direct line-by-line code inspection
- Startup sequence and healthcheck timing: HIGH — all intervals/retries visible in compose files
- patcher-cozy typo impact: LOW — behavior when undefined var used depends on runtime shell
- Build times (5-15 min for tom/fed): MEDIUM — from PITFALLS.md research (2026-03-20), consistent with known TypeScript monorepo build characteristics

**Research date:** 2026-03-23
**Valid until:** Stable — source files are local; valid until files change
