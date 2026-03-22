# Phase 4: Auth & Proxy Layer - Research

**Researched:** 2026-03-22
**Domain:** Docker Compose — Traefik v2 reverse proxy + LemonLDAP::NG SSO + self-signed certs
**Confidence:** HIGH (all findings from direct code inspection of the actual repository files)

## Summary

Phase 4 is a "run it and fix it" phase. The goal is to start `twake_auth` using `./wrapper.sh up -d twake_auth`, verify that Traefik is proxying traffic and LemonLDAP SSO is healthy, confirm all 3 URLs are accessible, and test login with `user1/user1`. Fix any blockers by updating scripts/config AND README before re-executing (same pattern as Phase 3).

Direct code inspection reveals one **known blocker** (port 80 already in use on the host) and three **suspected issues** (Traefik dashboard router missing labels, README Step 2 using wrong command, and compose-wrapper.sh timeout risk). The port 80 blocker is pre-identified and the user wants both resolution options documented.

This is the first phase where a browser will be used — it validates the full chain: Traefik → LemonLDAP → LDAP (from Phase 3). LemonLDAP has a `start_period: 120s` healthcheck, and `compose-wrapper.sh` has its own 5-minute (300s) health wait loop on top — timing is well-covered.

**Primary recommendation:** Document the port 80 conflict with two resolution options in README Step 2, fix the Traefik dashboard router labels, change README to use `./wrapper.sh up -d twake_auth`, then execute and verify.

---

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions
- Port 80 is ALREADY IN USE on the host machine — Traefik will fail to start
- Document BOTH options in README: (1) free the port by stopping the conflicting service, (2) change Traefik's mapped port
- The future automated script will check ports and let the user choose a custom port
- Port 443 is currently free but should also be checked
- Test all 3 URLs after deployment:
  - `https://auth.twake.local` — SSO portal (login page must display)
  - `https://manager.twake.local` — LemonLDAP admin interface
  - `https://traefik.twake.local` — Traefik dashboard
- Test actual login on the SSO portal with `user1` / `user1` credentials
- Browser must have the CA trusted (Phase 2) for HTTPS to work without warnings
- Minimal + URLs: command + docker ps verification + 3 URLs to test + login test + estimated wait time (~2-3 min, LemonLDAP has start_period: 120s)
- Port conflict check and solutions documented in the step
- Same fix-then-retry with clean restart approach as Phase 3

### Claude's Discretion
- Exact README formatting
- Whether to add a port check command before starting
- How to phrase the port conflict solutions
- Whether the port conflict documentation goes in the step itself or in a troubleshooting subsection

### Deferred Ideas (OUT OF SCOPE)
- Automated port conflict detection and custom port selection — future deploy.sh script
- Section "services créés sur l'hôte - risques de conflits" in README — to be added in Phase 7 consolidation
</user_constraints>

---

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|-----------------|
| DEPLOY-02 | Auth & proxy layer (twake_auth) starts successfully following only README instructions | Identified known port 80 blocker, README command mismatch (Step 2 uses compose-wrapper.sh directly), and Traefik dashboard router label gaps. All require fix-then-retry. LDAP dependency from Phase 3 is healthy. |
</phase_requirements>

---

## Standard Stack

This phase has no library choices to make. The stack is fixed by the existing files.

### Services in twake_auth (all 3)

| Service | Image | Purpose | Health Check |
|---------|-------|---------|--------------|
| lemonldap | yadd/lemonldap-ng-full:2026-01-23 | SSO portal + LDAP auth | `curl -f http://localhost/` — start_period: 120s, interval: 15s, retries: 5 |
| reverse-proxy | traefik:v2.11 | HTTP/HTTPS reverse proxy, routing | `traefik healthcheck --ping` — start_period: 20s, interval: 30s, retries: 3 |
| twake-docker-socket | tecnativa/docker-socket-proxy | Secure Docker socket access for Traefik | `pgrep haproxy` — start_period: 30s, interval: 30s, retries: 3 |

### Timing Analysis

| Service | start_period | Max healthy wait (retries × interval + start_period) |
|---------|-------------|------------------------------------------------------|
| lemonldap | 120s | 120s + (5 × 15s) = 195s |
| reverse-proxy | 20s | 20s + (3 × 30s) = 110s |
| twake-docker-socket | 30s | 30s + (3 × 30s) = 120s |

`compose-wrapper.sh` has its own 5-minute (300s) health wait loop specifically for LemonLDAP — this is the binding wait. `wrapper.sh`'s `wait_for_repo_health` uses 80 attempts × 3s = 240s per container (set in Phase 3). This is tight for LemonLDAP (potentially 195s) but within bounds; however, if LemonLDAP is slow on first pull, it may hit the 240s wrapper limit before compose-wrapper.sh's own loop takes over.

**Key insight:** `compose-wrapper.sh` has its own LemonLDAP health loop (300s), which runs AFTER `docker compose up -d`. `wrapper.sh` calls `compose-wrapper.sh` and ALSO calls `wait_for_repo_health` afterward. The compose-wrapper.sh loop will handle the real LemonLDAP wait; wrapper.sh's health function may see it already healthy. No timeout conflict expected.

---

## Architecture Patterns

### How `wrapper.sh up -d twake_auth` Works

```
wrapper.sh up -d twake_auth
  └── run_repo "up" "twake_auth" "" "-d"
        ├── check_deps("twake_auth")  → no deps defined, skip
        ├── cd twake_auth/
        ├── ./compose-wrapper.sh up -d
        │     ├── source ../.env
        │     ├── envsubst → config/lmConf-1.json
        │     ├── check certs → generate if missing
        │     ├── sudo docker compose --env-file ../.env up -d
        │     ├── [optional] restart reverse-proxy (if certs regenerated)
        │     ├── wait loop for lemonldap-ng healthy (300s timeout)
        │     └── docker exec lemonldap-ng rotateOidcKeys
        └── wait_for_repo_health("twake_auth")  [wrapper.sh inner loop]
              └── poll each container until healthy (80 × 3s = 240s each)
```

### Network Topology

```
Host port 80  → reverse-proxy container :80   → Traefik web entrypoint
Host port 443 → reverse-proxy container :443  → Traefik websecure entrypoint (TLS)

Traefik reads labels from Docker containers via docker-socket-proxy (tcp://twake-docker-socket:2375)

Routing (all HTTPS via websecure):
  auth.twake.local     → lemonldap container :80 (via traefik label: lemonldap service)
  manager.twake.local  → lemonldap container :80 (via traefik label: lemonldap-man router)
  traefik.twake.local  → reverse-proxy container :8080 (Traefik API/dashboard)

LemonLDAP authenticates against:
  ldap://ldap:389 (container name 'ldap' on twake-network, from Phase 3)
  bind DN: cn=admin,${LDAP_BASE_DN}  password: admin
```

### Traefik Configuration

**Static config** (`traefik/config/traefik.toml`):
- `entryPoints.web` on :80
- `entryPoints.websecure` on :443 with TLS
- Docker provider via `tcp://twake-docker-socket:2375`
- File provider watching `traefik/config/dynamic.toml`
- `[api] insecure = true` — dashboard on :8080

**Dynamic config** (`traefik/config/dynamic.toml`):
- TLS cert: `twake-server-fullchain.pem` + `twake-server.key`
- Default TLS store pointing to same cert
- `insecureSkipVerify = true` transport for backend services
- CORS middleware defined

---

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| LemonLDAP config generation | Manual config file editing | `envsubst` in compose-wrapper.sh (already implemented) | Consistent with all other service configs in the project |
| Certificate generation | Custom cert scripts | `generate-cert.sh` (auto-called by compose-wrapper.sh) | Already handles CA + server cert + fullchain |
| OIDC key rotation | Manual key management | `rotateOidcKeys` called by compose-wrapper.sh (already implemented) | LemonLDAP ships the tool |
| Port conflict detection | Custom port scanning script | Document manual steps; defer to v2 DX-02 | Locked as deferred in CONTEXT.md |

---

## Common Pitfalls

### Pitfall 1: Port 80 Already in Use (KNOWN BLOCKER)

**What goes wrong:** `docker compose up` fails with `bind: address already in use` when Traefik tries to bind to host port 80. The entire `twake_auth` group fails to start.

**Why it happens:** A host process (confirmed by `ss -tlnp` showing 0.0.0.0:80 LISTEN) is already using port 80. On this machine, port 80 is bound but the process runs as root (not detectable without sudo). Common culprits: Apache2, nginx, Caddy, or another Docker container with a host port mapping.

**Current state:** Port 443 is free. Port 80 is occupied.

**How to avoid / resolve (two options to document in README):**
- **Option A — Free the port:** Identify and stop the process using port 80. `sudo ss -tlnp sport = :80` shows which service; `sudo systemctl stop <service>` stops it.
- **Option B — Change Traefik's mapped port:** Edit `twake_auth/docker-compose.yml` lines 38-39, change `80:80` to e.g. `8080:80`. All downstream traffic that relies on port 80 redirect may need adjustment. This is the safer option if the conflicting service is needed.

**Warning signs:** `Error response from daemon: driver failed programming external connectivity on endpoint reverse-proxy ... bind: address already in use`

### Pitfall 2: README Step 2 Uses Wrong Command (KNOWN BUG)

**What goes wrong:** README Step 2 currently says `cd twake_auth && ./compose-wrapper.sh up -d && cd ..`. This bypasses `wrapper.sh`'s `wait_for_repo_health` function and skips the `check_deps` call. The newcomer doesn't get the health-waiting feedback.

**Why it happens:** README was not updated in Phase 3 (only Step 1 was fixed then).

**How to avoid:** Replace Step 2 with `./wrapper.sh up -d twake_auth` (same pattern established in Phase 3 for Step 1).

**Note:** `compose-wrapper.sh` itself has its own LemonLDAP health wait (300s), so the newcomer WILL see health feedback even with the wrong command. But using `wrapper.sh` is consistent and is the documented pattern.

### Pitfall 3: Traefik Dashboard Router Missing Labels

**What goes wrong:** `traefik.twake.local` may not be reachable over HTTPS, or may not route correctly.

**Root cause:** The `reverse-proxy` service labels for the Traefik dashboard router are incomplete:

```yaml
# Current labels (reverse-proxy service):
- "traefik.http.routers.traefik.rule=Host(`traefik.${BASE_DOMAIN}`)"
- "traefik.http.services.traefik.loadbalancer.server.port=8080"
- "traefik.http.middlewares.redirect-to-https.redirectscheme.scheme=https"
```

Missing: `traefik.http.routers.traefik.entrypoints=websecure` and `traefik.http.routers.traefik.tls=true`.

Without `entrypoints=websecure`, the router defaults to the `web` entrypoint (port 80). This means `traefik.twake.local` would only be accessible on HTTP (port 80), not HTTPS. Since port 80 has the conflict (or may be redirected to HTTPS), this could cause the dashboard URL to be unreachable via HTTPS.

**How to avoid:** Add the missing labels to the reverse-proxy service:
```yaml
- "traefik.http.routers.traefik.entrypoints=websecure"
- "traefik.http.routers.traefik.tls=true"
```

**Caveat:** This needs to be verified by actually running the deployment. It's possible Traefik v2 auto-detects TLS entrypoints differently. Test first; fix if `traefik.twake.local` is unreachable.

### Pitfall 4: LemonLDAP Manager Router Missing Service Port Label

**What goes wrong:** `manager.twake.local` may not route to the correct port.

**Root cause:** The `lemonldap-man` router has no explicit service label for load balancer port:
```yaml
# lemonldap-auth has the service label:
- "traefik.http.services.lemonldap.loadbalancer.server.port=80"
# lemonldap-man does NOT have its own service label
```

In Traefik v2, when multiple routers exist on the same container and only one service is explicitly defined, all routers on that container default to the single defined service. So `lemonldap-man` should auto-use the `lemonldap` service (port 80). This is likely fine — test to confirm.

### Pitfall 5: LemonLDAP Depends on LDAP Being Healthy

**What goes wrong:** If LDAP (Phase 3) is not healthy when LemonLDAP starts, login will fail even though the portal displays.

**Why it happens:** LemonLDAP connects to `ldap://ldap:389` to authenticate. The container name `ldap` resolves because both are on `twake-network`.

**How to avoid:** Verify Phase 3 containers are healthy before running Phase 4. The `wrapper.sh` `check_deps` map does NOT include twake_auth depending on ldap (it only requires lemonldap-ng for chat and tmail apps). Pre-check command: `docker inspect --format '{{.State.Health.Status}}' ldap`.

### Pitfall 6: Browser CA Trust Required for HTTPS URLs

**What goes wrong:** All 3 test URLs use HTTPS with the self-signed Twake CA. Without the CA trusted in the browser, every URL shows `NET::ERR_CERT_AUTHORITY_INVALID`.

**Why it happens:** Certs were documented in Phase 2 / SSL section. Browser trust must be done before testing URLs.

**How to avoid:** README SSL section already covers this. README Step 2 should remind the user that CA must be trusted (reference the SSL section).

### Pitfall 7: Clean Restart Requires Removing LemonLDAP Config Volume

**What goes wrong:** If LemonLDAP fails and a clean restart is needed, `docker compose down` alone may leave the generated `lmConf-1.json` stale.

**How to avoid:** Clean restart for twake_auth is `sudo docker compose -f twake_auth/docker-compose.yml down -v`. This removes any containers and unnamed volumes. The `lmConf-1.json` is bind-mounted (not a named volume), so it persists — but `compose-wrapper.sh` regenerates it via `envsubst` on every `up` action, so it's always fresh.

---

## Code Examples

### Check Port Availability Before Starting

```bash
# Check port 80
sudo ss -tlnp sport = :80
# If output shows a process, identify it and either stop it or change Traefik's mapping

# Check port 443
sudo ss -tlnp sport = :443
# Should be empty (confirmed free)
```

### Deploy twake_auth (Correct Command)

```bash
# From project root (not from twake_auth/ subdirectory)
./wrapper.sh up -d twake_auth
```

This calls `compose-wrapper.sh up -d` which:
1. Generates `config/lmConf-1.json` from template via `envsubst`
2. Checks for certs and generates if missing (`traefik/ssl/`)
3. Runs `sudo docker compose --env-file ../.env up -d`
4. Optionally restarts `reverse-proxy` if certs were regenerated
5. Waits up to 300s for `lemonldap-ng` to become healthy
6. Runs `rotateOidcKeys` in the LemonLDAP container

### Verify All 3 Containers Healthy

```bash
sudo docker compose -f twake_auth/docker-compose.yml ps
# Expected: all 3 show (healthy) in STATUS column
# lemonldap-ng: healthy (takes longest, ~2-3 min)
# reverse-proxy: healthy
# docker-socket: healthy
```

### Test URLs After Deployment

```
https://auth.twake.local        — LemonLDAP SSO portal (login page)
https://manager.twake.local     — LemonLDAP admin interface
https://traefik.twake.local     — Traefik dashboard
```

Browser must have `twake_auth/traefik/ssl/root-ca.pem` trusted (covered in Phase 2 SSL section).

Login test on `https://auth.twake.local`: username `user1`, password `user1`.

### Fix Traefik Dashboard Router Labels (if needed)

In `twake_auth/docker-compose.yml`, the `reverse-proxy` labels section should include:

```yaml
labels:
  - "traefik.enable=true"
  - "traefik.http.routers.traefik.rule=Host(`traefik.${BASE_DOMAIN}`)"
  - "traefik.http.routers.traefik.entrypoints=websecure"     # ADD THIS
  - "traefik.http.routers.traefik.tls=true"                  # ADD THIS
  - "traefik.http.services.traefik.loadbalancer.server.port=8080"
  - "traefik.http.middlewares.redirect-to-https.redirectscheme.scheme=https"
```

### Clean Restart for twake_auth

```bash
sudo docker compose -f twake_auth/docker-compose.yml down
# Then re-run:
./wrapper.sh up -d twake_auth
```

Note: No `-v` needed for twake_auth since LemonLDAP config is bind-mounted and regenerated by compose-wrapper.sh on each `up`.

---

## State of the Art

| Old Approach | Current Approach | Notes |
|--------------|------------------|-------|
| Traefik v1 TOML-only config | Traefik v2 with Docker provider labels | Project already uses v2.11 |
| LemonLDAP static config files | Template + envsubst at runtime | compose-wrapper.sh handles this |
| Manual cert generation | Auto-generation via compose-wrapper.sh on first run | Checks for missing cert files |

---

## Open Questions

1. **Will the Traefik dashboard router work without `entrypoints=websecure` label?**
   - What we know: The label is absent. Traefik v2 defaults to all entrypoints if none specified, but TLS is configured at the entrypoint level. The dashboard may be reachable on HTTP only without the label.
   - What's unclear: Exact Traefik v2.11 behavior for routers with no entrypoints label when the container also exposes the `websecure` entrypoint.
   - Recommendation: Test first. If `traefik.twake.local` is not reachable via HTTPS, add the missing labels.

2. **What process is using port 80?**
   - What we know: Port 80 is bound on 0.0.0.0 by a root-owned process (not identifiable without sudo). It is not Apache2, nginx, Caddy, or lighttpd (all inactive). It is not a Docker container with a mapped port.
   - What's unclear: The exact service. Could be a snap service, a user-level daemon, or something else.
   - Recommendation: Document `sudo ss -tlnp sport = :80` as the diagnostic command in the README. Present both Option A (stop it) and Option B (change Traefik mapping) with equal weight.

3. **Does wrapper.sh's `wait_for_repo_health` conflict with compose-wrapper.sh's own health loop?**
   - What we know: compose-wrapper.sh waits 300s for LemonLDAP before exiting. wrapper.sh then calls `wait_for_repo_health` which polls each container for up to 240s. If compose-wrapper.sh succeeded (LemonLDAP healthy), wrapper.sh's loop will find it already healthy and exit quickly.
   - What's unclear: Whether there's a race if lemonldap-ng transitions to unhealthy briefly after compose-wrapper.sh's loop exits.
   - Recommendation: No pre-emptive fix needed. Observe actual behavior.

---

## Validation Architecture

### Test Framework

| Property | Value |
|----------|-------|
| Framework | None (infrastructure/ops phase — bash scripts and docker commands) |
| Config file | N/A |
| Quick run command | `sudo docker compose -f twake_auth/docker-compose.yml ps --format "table {{.Name}}\t{{.Status}}"` |
| Full suite command | See Phase Requirements Test Map below |

### Phase Requirements → Test Map

| Req ID | Behavior | Test Type | Automated Command | File Exists? |
|--------|----------|-----------|-------------------|-------------|
| DEPLOY-02 | twake_auth 3 containers all healthy | smoke | `sudo docker inspect --format '{{.State.Health.Status}}' lemonldap-ng reverse-proxy docker-socket` | ❌ Wave 0 — run after deploy |
| DEPLOY-02 | auth.twake.local SSO portal loads | manual | Browser: `https://auth.twake.local` | ❌ Manual |
| DEPLOY-02 | manager.twake.local admin UI loads | manual | Browser: `https://manager.twake.local` | ❌ Manual |
| DEPLOY-02 | traefik.twake.local dashboard loads | manual | Browser: `https://traefik.twake.local` | ❌ Manual |
| DEPLOY-02 | Login with user1/user1 succeeds | manual | Browser login form at `https://auth.twake.local` | ❌ Manual |
| DEPLOY-02 | ./wrapper.sh up -d twake_auth exits 0 | smoke | `./wrapper.sh up -d twake_auth; echo $?` | ❌ Wave 0 — execute script |

### Sampling Rate

- Per task commit: `sudo docker compose -f twake_auth/docker-compose.yml ps`
- Per wave merge: All 3 containers healthy + all 3 URLs verified in browser
- Phase gate: Full suite (all containers healthy + all URLs accessible + login test) before `/gsd:verify-work`

### Wave 0 Gaps

- [ ] No test framework setup needed — this is a Docker ops phase
- [ ] Health checks are defined in docker-compose.yml (already exist)
- [ ] Browser URL tests are manual-only (no automated browser testing in scope)

None — existing test infrastructure (docker inspect + docker compose ps) covers automated checks. Manual browser verification covers the URL + login tests.

---

## Sources

### Primary (HIGH confidence)
- Direct file inspection: `twake_auth/docker-compose.yml` — service definitions, ports, healthchecks, labels
- Direct file inspection: `twake_auth/compose-wrapper.sh` — full flow: envsubst, cert check, docker compose up, LemonLDAP health wait, OIDC rotation
- Direct file inspection: `twake_auth/traefik/config/traefik.toml` — Traefik static config, entrypoints, providers
- Direct file inspection: `twake_auth/traefik/config/dynamic.toml` — TLS cert config, CORS middleware
- Direct file inspection: `twake_auth/generate-cert.sh` — wildcard cert generation for `*.BASE_DOMAIN`
- Direct file inspection: `wrapper.sh` — orchestrator, health polling (80 × 3s = 240s), compose-wrapper.sh delegation
- Direct file inspection: `README.md` — current Step 2 uses wrong command (`cd twake_auth && ./compose-wrapper.sh`)
- System inspection: `ss -tlnp sport = :80` — confirmed port 80 is occupied; port 443 is free
- Docker inspection: `docker ps` — no current Traefik container running

### Secondary (MEDIUM confidence)
- Phase 3 plan (`03-01-PLAN.md`) — established fix-then-retry pattern, README update scope
- Phase 3 context (`03-CONTEXT.md`) — confirmed fix-then-retry with clean restart, minimal README updates

---

## Metadata

**Confidence breakdown:**
- Known blockers: HIGH — confirmed by direct code/system inspection
- Architecture flow: HIGH — traced through all 3 scripts
- Traefik label gaps: MEDIUM — identified structurally; actual runtime behavior needs verification
- Timing analysis: HIGH — calculated from docker-compose.yml values
- URL behavior: MEDIUM — requires actual deployment to confirm

**Research date:** 2026-03-22
**Valid until:** 2026-04-22 (stable infrastructure, no fast-moving dependencies)
