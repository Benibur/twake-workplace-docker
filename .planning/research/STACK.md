# Stack Research

**Domain:** Docker Compose multi-service deployment audit and improvement
**Researched:** 2026-03-20
**Confidence:** HIGH (core tooling), MEDIUM (some ecosystem recommendations)

---

## Context: What This Stack Is Auditing

The twake-workplace-docker repo uses a multi-file Docker Compose setup with a root `docker-compose.yaml` that uses the `include` directive to pull in 5 of 9 service-specific compose files. Each service has its own `docker-compose.yml` and a `compose-wrapper.sh` that generates config dynamically from a root `.env` file. The stack uses Traefik as a reverse proxy, LemonLDAP-NG for auth, and `*.twake.local` wildcard domains with a self-signed CA certificate.

This research answers: what tools and practices does a 2025 engineer reach for when auditing and improving this kind of setup?

---

## Recommended Stack

### Core Technologies

| Technology | Version | Purpose | Why Recommended |
|------------|---------|---------|-----------------|
| Docker Compose v2 (Compose Specification) | v2.27+ (bundled with Docker 26+) | Orchestrate multi-service stack | v2 is the maintained CLI; v1 (`docker-compose`) is deprecated since July 2023. The Compose Specification replaced versioned file formats — drop `version: '3.8'` from all files. |
| DCLint (docker-compose-linter) | v3.0.0+ | Lint and validate Compose files for errors and style violations | The only dedicated Compose linter with configurable rules, auto-fix capability, CI integration, and pre-commit hook support. Built-in `docker compose config` validates syntax but ignores style. |
| mkcert | latest (Go binary, no version pinning needed) | Generate locally-trusted TLS certificates for `*.twake.local` | Zero-config tool that installs a local CA into the system trust store. Browsers and system tools trust mkcert certs natively. The current repo's self-signed CA approach requires manual browser exceptions — mkcert eliminates that. |
| `docker compose config` | bundled with Docker | Render merged compose config and validate YAML schema | First-pass validation. Always run this after any compose file change. Detects YAML syntax errors and undefined variable references. |

### Supporting Libraries / Tools

| Library | Version | Purpose | When to Use |
|---------|---------|---------|-------------|
| `pg_isready` | bundled with postgres image | PostgreSQL health check command | Use in `healthcheck.test` for postgres containers. Already used correctly in this repo's postgres service. |
| `ldapsearch` | bundled with openldap image | OpenLDAP health check command | Use in `healthcheck.test` for LDAP containers. Already used correctly in this repo. |
| `curl` | must exist in the target image | HTTP endpoint health checks | Use for web service health checks (Traefik, LemonLDAP). Verify `curl` exists in the image before relying on it — it's absent from many minimal images. |
| `traefik healthcheck --ping` | bundled with Traefik image | Traefik-native health check | Preferred over curl for Traefik. Already used correctly in this repo. |
| `tecnativa/docker-socket-proxy` | latest | Secure Docker socket access for Traefik | Prevents exposing raw `/var/run/docker.sock` to Traefik — reduces attack surface. Already used in this repo. |

### Development Tools

| Tool | Purpose | Notes |
|------|---------|-------|
| `docker compose --dry-run` | Preview what compose would do without changing state | Works with `up`, `down`, `start` etc. Useful for validating compose changes before applying. Available as `docker compose alpha dry-run` in older releases. |
| `docker compose logs --follow --since 1m` | Tail logs from all services or a specific service | Faster triage than checking containers individually. Use `--filter service=<name>` to isolate one service. |
| `docker compose ps` | Show container status and health state | Shows `healthy`/`unhealthy`/`starting` states. Essential for verifying startup order is working. |
| `docker compose events` | Stream real-time events from the Docker daemon | Useful for observing startup sequence and container lifecycle events during debugging. |
| `docker inspect <container>` | Inspect health check results and exit codes | Shows the last 5 health check results with stdout/stderr and exit codes — critical for debugging failing health checks. |
| `hostctl` or manual `/etc/hosts` script | Manage `/etc/hosts` entries for `*.twake.local` domains | `hostctl` is a cross-platform CLI for managing hosts file entries cleanly. Alternative: a documented shell script using `sudo tee -a /etc/hosts`. Either approach beats ad hoc manual edits. |

---

## Installation

```bash
# DCLint — lint Docker Compose files
npm install -g dclint
# or without install:
npx dclint .

# mkcert — locally trusted TLS certs (Debian/Ubuntu)
sudo apt install libnss3-tools
curl -JLO "https://dl.filippo.io/mkcert/latest?for=linux/amd64"
chmod +x mkcert-v*-linux-amd64
sudo mv mkcert-v*-linux-amd64 /usr/local/bin/mkcert
mkcert -install

# Generate wildcard cert for twake.local
mkcert "*.twake.local" twake.local

# Validate compose config (no install needed)
docker compose config

# hostctl (optional, for /etc/hosts management)
# Download from: https://github.com/guumaster/hostctl/releases
```

---

## Compose-Specific Patterns for This Project

### Health Check Pattern (HIGH confidence)

Use `depends_on` with `condition: service_healthy` — not just `condition: service_started`. The difference matters: `service_started` only confirms the container process launched; `service_healthy` waits for the healthcheck to pass. For databases (postgres, mongo, couchdb), services that depend on them will crash-loop without this.

```yaml
# In the service that needs postgres to be ready:
depends_on:
  postgres:
    condition: service_healthy
    restart: true  # restart this service if postgres restarts
```

Key parameters for health checks on slow-starting services (like LemonLDAP):
- `start_period`: grace period before failed checks count — set to 60s-120s for Java/complex services
- `interval`: how often to check — 15-30s is standard
- `retries`: how many failures before marking unhealthy — 3-5

### `include` Directive for Cross-File Dependencies (MEDIUM confidence)

Services from included compose files ARE accessible via `depends_on` in the root file. This means the root `docker-compose.yaml` can declare startup ordering between services defined in different sub-compose files. This is the correct mechanism to enforce that app services (chat, tmail) wait for DB services.

```yaml
# root docker-compose.yaml
include:
  - twake_db/docker-compose.yml
  - twake_auth/docker-compose.yml
  - chat_app/docker-compose.yml

services:
  # Can reference postgres (from twake_db) in depends_on here
  # OR add depends_on inside the sub-compose files that share the twake-network
```

**Limitation:** `depends_on` only works within the same resolved application model. The sub-compose files can't reference services from other sub-compose files via `depends_on` — only the root file can cross-reference. This means startup ordering between services in different sub-files must be declared at the root level.

### `version` Field Removal (HIGH confidence)

The `version:` top-level field is obsolete as of Docker Compose v2. Docker Compose v2 ignores it entirely and uses the Compose Specification. All compose files in this repo that declare `version: '3.8'` should have that line removed. It causes a deprecation warning that clutters output and misleads users.

### `.env` File Management (HIGH confidence)

The repo uses a single root `.env` file that wrapper scripts read. Best practices:

- Commit `.env.example` with all variable names and placeholder/safe-default values, but no real secrets
- Never commit `.env` itself (add to `.gitignore`)
- Use `${VAR:?Error: VAR is required}` syntax in compose files for required variables — this causes `docker compose config` to fail with a clear message if the variable is unset
- Use `${VAR:-default}` for optional variables with safe defaults

### Compose Profiles for Optional Services (MEDIUM confidence)

The repo has optional services (e.g., LinShare is heavy). Compose profiles let you mark services as opt-in:

```yaml
services:
  linshare:
    profiles: ["full", "linshare"]
    # only starts when: docker compose --profile full up
```

Services without a `profiles:` key always start by default. This is useful for documenting which services are optional vs core.

---

## Alternatives Considered

| Recommended | Alternative | When to Use Alternative |
|-------------|-------------|-------------------------|
| DCLint for Compose linting | `yamllint` alone | If you only care about YAML validity, not Compose-specific rules. `yamllint` has no knowledge of Compose schema. |
| mkcert for local TLS | Manual OpenSSL CA + cert generation | If you need a CA that works inside containers too (mkcert installs only into host trust stores). For in-container trust, you'd still need to distribute the CA cert into images. |
| Native `depends_on` + `healthcheck` | `wait-for-it.sh` / `dockerize` scripts | Legacy projects that predate Compose v2. New projects should use native healthchecks — `wait-for-it` adds image bloat and requires injection into entrypoints. |
| `docker compose config` | Manual YAML validation | Never use manual validation for Compose files — Compose merges env vars and anchors in ways YAML validators can't replicate. |
| Single root `.env` file | Per-service `.env` files | Per-service files are cleaner in fully modular setups. This repo's wrapper architecture is already committed to a single root `.env`, so changing that is out of scope. |

---

## What NOT to Use

| Avoid | Why | Use Instead |
|-------|-----|-------------|
| `docker-compose` (v1 CLI) | Deprecated July 2023, unmaintained, produces different behavior from v2 in edge cases. The hyphenated command is a red flag in docs. | `docker compose` (v2, space-separated, bundled with Docker Desktop and Docker Engine 23+) |
| `version: '3.8'` in compose files | Obsolete field that triggers deprecation warnings in Compose v2. Adds noise to output and misleads readers into thinking version-specific behavior applies. | Remove the field entirely. Compose Specification is implied. |
| `wait-for-it.sh` / `dockerize` in new services | Requires injecting scripts into container images, adds maintenance burden, and is superseded by native `depends_on` + `condition: service_healthy`. | Native `healthcheck` + `depends_on` with `condition: service_healthy` |
| Hardcoded IPs in `extra_hosts` without documentation | This repo uses `extra_hosts` with hardcoded IPs (e.g., `172.27.0.100` for Traefik). Without documentation, newcomers don't understand why or what to do if there's a subnet conflict. | Document the IP allocation explicitly in README. Consider moving to service DNS names where possible. |
| Exposing `/var/run/docker.sock` directly to Traefik | Gives Traefik full Docker daemon access — a privilege escalation vector. | `tecnativa/docker-socket-proxy` (already used in this repo — keep it) |
| Port bindings on internal-only services | Opening `5432` or `389` to the host is unnecessary for services that only need container-to-container communication. This repo already comments these out — maintain that practice. | Comment out or remove `ports:` for internal-only services. Use the shared Docker network for inter-service communication. |

---

## Stack Patterns by Variant

**If auditing startup ordering failures:**
- Run `docker compose ps` to check which services are `unhealthy`
- Run `docker inspect <container_name>` and look at `State.Health.Log` for the last 5 check results
- The most common cause is `start_period` being too short for slow-starting services

**If debugging environment variable issues:**
- Run `docker compose config` — it renders the fully-interpolated compose file with all env vars substituted
- Missing or misspelled `.env` variables show up here before containers start
- Check that wrapper scripts (`compose-wrapper.sh`) correctly export variables before calling compose

**If a service in one sub-compose file needs to wait for a service in another:**
- Add the `depends_on` declaration to the root `docker-compose.yaml` level
- Sub-compose files cannot cross-reference each other — only the root can resolve cross-file dependencies

**If a newcomer hits "image not found" for private Linagora registry images:**
- Document the registry URL and login procedure in README
- Provide a `.env` variable to override image names so users can substitute public alternatives where they exist
- For images with no public alternative, document this clearly as a prerequisite (not a setup step)

---

## Version Compatibility

| Component | Compatible With | Notes |
|-----------|-----------------|-------|
| Docker Compose v2 (`include` directive) | Docker Engine 23.0+ / Docker Desktop 4.18+ | `include` was added in Compose v2.20 (Docker 24+). If users have older Docker, they'll get "unknown field: include". Document minimum Docker version. |
| DCLint v3.x | Node.js 20.19.0+ | Requires modern Node. Alternatively use `npx` or the Docker image `zavoloklom/dclint` to avoid Node version issues. |
| Traefik v2.11 (currently in repo) | LemonLDAP-NG 2026-01-23 image | Repo already uses these versions — no changes needed here. |
| `bitnamilegacy/valkey` | Any Compose version | The `bitnamilegacy` namespace signals this image is maintained for legacy compatibility, not the preferred namespace. Monitor for deprecation. |

---

## Sources

- [GitHub: zavoloklom/docker-compose-linter (DCLint)](https://github.com/zavoloklom/docker-compose-linter) — Installation options, rules, v3.0.0 pre-commit example (HIGH confidence)
- [Docker Docs: Control startup order](https://docs.docker.com/compose/how-tos/startup-order/) — `depends_on` conditions, native healthcheck patterns (HIGH confidence)
- [Docker Docs: Include directive](https://docs.docker.com/compose/how-tos/multiple-compose-files/include/) — Cross-file service references, path handling (HIGH confidence)
- [Docker Docs: Environment variable best practices](https://docs.docker.com/compose/how-tos/environment-variables/best-practices/) — `.env` management, secrets vs env vars (HIGH confidence)
- [Docker Docs: Legacy versions](https://docs.docker.com/reference/compose-file/legacy-versions/) — `version` field obsolete as of Compose v2 (HIGH confidence)
- [GitHub: FiloSottile/mkcert](https://github.com/FiloSottile/mkcert) — Zero-config local CA and cert generation (HIGH confidence)
- [Docker Compose: Profiles](https://docs.docker.com/compose/how-tos/profiles/) — Optional service activation (HIGH confidence)
- [WebSearch: Compose v5 Go SDK, 2025](https://www.docker.com/blog/new-docker-compose-v2-and-v1-deprecation/) — v5 functionally identical to v2, introduces Go SDK (MEDIUM confidence — blog post)
- [WebSearch: dclint rules and features](https://medium.com/@zavoloklom/linting-and-formating-docker-compose-files-db734d10a73e) — Rule examples, auto-fix, CI integration (MEDIUM confidence — author's own blog)

---

*Stack research for: Docker Compose multi-service deployment audit (twake-workplace-docker)*
*Researched: 2026-03-20*
