# Architecture Research

**Domain:** Complex multi-service Docker Compose deployment (9 sub-projects)
**Researched:** 2026-03-20
**Confidence:** HIGH — grounded in actual codebase inspection + official Docker documentation

---

## Standard Architecture

### System Overview

```
┌──────────────────────────────────────────────────────────────────────┐
│                     Host: Docker bridge network                       │
│                     twake-network (172.27.0.0/16)                    │
├──────────────────────────────────────────────────────────────────────┤
│                                                                      │
│   INGRESS LAYER (twake_auth)                                         │
│   ┌────────────────────────┐  ┌──────────────────────────┐          │
│   │  Traefik (reverse-proxy)│  │  LemonLDAP (SSO/OIDC)    │          │
│   │  172.27.0.100 (fixed IP)│  │  auth.twake.local        │          │
│   │  :80, :443              │  │                          │          │
│   └────────────┬────────────┘  └──────────────────────────┘          │
│                │ routes via labels                                    │
├────────────────┼─────────────────────────────────────────────────────┤
│                │                                                      │
│   APPLICATION LAYER (separate compose projects)                      │
│   ┌──────────┐ ┌──────────┐ ┌──────────┐ ┌──────────┐ ┌──────────┐ │
│   │ meet_app │ │linshare  │ │cozy_stack│ │calendar  │ │ tmail    │ │
│   │livekit   │ │backend   │ │cozy-stack│ │sabre_dav │ │backend   │ │
│   │backend   │ │ui-user   │ │patcher   │ │side-svc  │ │web-ui    │ │
│   │frontend  │ │ui-admin  │ │          │ │frontends │ │opensearch│ │
│   └──────────┘ └──────────┘ └──────────┘ └──────────┘ └──────────┘ │
│   ┌──────────┐ ┌──────────┐                                         │
│   │onlyoffice│ │ chat_app │                                         │
│   │doc-server│ │synapse   │                                         │
│   │patcher   │ │tom, fed  │                                         │
│   │          │ │chat      │                                         │
│   └──────────┘ └──────────┘                                         │
│                                                                      │
├──────────────────────────────────────────────────────────────────────┤
│                                                                      │
│   DATA LAYER (twake_db — started first, always running)             │
│   ┌──────────┐ ┌──────────┐ ┌──────────┐ ┌──────────┐ ┌──────────┐ │
│   │PostgreSQL│ │ MongoDB  │ │ CouchDB  │ │ OpenLDAP │ │  Valkey  │ │
│   └──────────┘ └──────────┘ └──────────┘ └──────────┘ └──────────┘ │
│   ┌──────────┐ ┌──────────┐                                         │
│   │RabbitMQ  │ │Cassandra │ (+ MinIO for object storage)            │
│   └──────────┘ └──────────┘                                         │
│                                                                      │
└──────────────────────────────────────────────────────────────────────┘
```

Data flows bottom-up: databases are infrastructure, apps depend on them, Traefik routes inbound traffic down to apps.

### Component Responsibilities

| Component | Responsibility | Compose Project |
|-----------|----------------|-----------------|
| Traefik | TLS termination, routing via container labels, fixed IP 172.27.0.100 | twake_auth |
| LemonLDAP::NG | SSO portal, OIDC provider for all apps | twake_auth |
| Docker Socket Proxy | Secure Traefik access to Docker API | twake_auth |
| OpenLDAP | Canonical user directory (source of truth for identities) | twake_db |
| PostgreSQL | Relational data (meet, linshare, onlyoffice, synapse, tom, fed, calendar) | twake_db |
| MongoDB | Document data (LinShare, calendar/sabre, esn) | twake_db |
| CouchDB | Cozy Stack document storage | twake_db |
| Valkey (Redis) | Session cache, real-time messaging queue | twake_db |
| RabbitMQ | Async message bus (chat, onlyoffice, tmail) | twake_db |
| Cassandra | Wide-column store (tmail distributed backend) | twake_db |
| MinIO | Object/blob storage | twake_db |

---

## Current Project Structure (Actual)

```
twake-workplace-docker/
├── .env                          # Root: BASE_DOMAIN, LDAP_BASE_DN, MAIL_DOMAIN only
├── docker-compose.yaml           # Root: include-based (only 5/9 sub-projects listed — INCOMPLETE)
├── wrapper.sh                    # Orchestrator: sequential start/stop with health-wait logic
│
├── twake_db/                     # Layer 1 — Data
│   ├── docker-compose.yml
│   ├── compose-wrapper.sh        # Generates: ldap/bootstrap/users.ldif from template
│   ├── ldap/bootstrap/
│   │   └── users.ldif.template   # Template expanded via envsubst
│   ├── postgres/init-db-postgres/ # SQL init scripts
│   └── rabbitmq/entrypoint.sh
│
├── twake_auth/                   # Layer 2 — Auth + Proxy (must start after twake_db)
│   ├── docker-compose.yml
│   ├── compose-wrapper.sh        # Generates: lmConf-1.json, SSL certs; waits for LemonLDAP
│   ├── config/lmConf-1.json.template
│   ├── generate-cert.sh          # Self-signed CA + server cert generation
│   └── traefik/ssl/              # root-ca.crt / root-ca.pem / root-ca.key / twake-server.pem
│                                 # NOTE: Other sub-projects volume-mount certs from here
│
├── meet_app/                     # Application sub-projects (order matters)
├── linshare_app/
├── cozy_stack/
├── onlyoffice_app/               # NOTE: No compose-wrapper.sh — uses docker compose directly
├── calendar_app/
├── tmail_app/
└── chat_app/                     # Last — depends on lemonldap-ng being healthy
```

### Structure Rationale

- **Flat sub-project layout:** Each service cluster owns its compose file + config. Clear ownership, easy to add/remove.
- **Root `.env` is minimal:** Only 3 vars (`BASE_DOMAIN`, `LDAP_BASE_DN`, `MAIL_DOMAIN`). All services read it via `--env-file ../.env`.
- **`compose-wrapper.sh` per project:** Pre-flight step to generate config files from templates before starting Docker services. Not a Docker feature — a shell convention.
- **`wrapper.sh` at root:** The "orchestrator" that knows startup order, handles health-waiting between layers, and dispatches to each sub-project's wrapper.
- **Hardcoded credentials in compose files:** Passwords for databases, secrets for services are inline (appropriate for dev/local POC; not for production).

---

## Architectural Patterns

### Pattern 1: Shared External Network as Integration Bus

**What:** All compose projects declare `twake-network` as `external: true`. The network is pre-created (`docker network create twake-network --subnet=172.27.0.0/16`) before any project starts. Traefik gets a fixed IP on this network (172.27.0.100). All services use container-name DNS resolution to reach each other.

**When to use:** When separate compose projects need to communicate. External means Compose won't try to create or destroy it when projects start/stop — the network outlives any individual project.

**Trade-offs:** Simple, effective, resilient. The downside: if the network doesn't exist, every `docker compose up` fails immediately with "network not found." Pre-creation is a mandatory, undocumented prerequisite in many setups.

**Example (from twake_db/docker-compose.yml):**
```yaml
networks:
  twake-network:
    external: true
```

**Example (from twake_auth/docker-compose.yml — fixed IP for Traefik):**
```yaml
networks:
  twake-network:
    ipv4_address: 172.27.0.100
```

**Implication for audit:** Every app references `172.27.0.100` in `extra_hosts` entries to reach Traefik. If the subnet changes, all `extra_hosts` entries break. This is a brittleness hotspot.

---

### Pattern 2: envsubst Pre-Flight Configuration Generation

**What:** Each `compose-wrapper.sh` runs `envsubst` before calling `docker compose up`. Template files (e.g., `lmConf-1.json.template`, `users.ldif.template`) contain shell variable placeholders like `${BASE_DOMAIN}`. The wrapper sources the root `.env`, then calls `envsubst` to produce the real config file.

**When to use:** When a service requires a configuration file format that Docker Compose variable interpolation can't handle natively (JSON, LDIF, YAML with complex structure).

**Trade-offs:** Powerful and widely understood. Risk: if a template variable is missing, envsubst silently outputs an empty string — no error. The explicit check (`if [ ! -f ... ]`) in the wrappers partially mitigates this but checks file existence, not content validity.

**Example (from twake_db/compose-wrapper.sh):**
```bash
set -a
source ../.env
set +a

envsubst '$BASE_DOMAIN $LDAP_BASE_DN' < ldap/bootstrap/users.ldif.template \
  > ldap/bootstrap/users.ldif
```

**Variable scoping note:** `envsubst '$VAR1 $VAR2'` (with single-quoted variable list) restricts substitution to only the named variables. Without this argument, ALL shell environment variables would be substituted — which can corrupt JSON/YAML files that contain `$` for other purposes (e.g., PostgreSQL connection strings).

**Implication for audit:** `onlyoffice_app` has no `compose-wrapper.sh` and no template files — it relies on Docker Compose `${VAR}` interpolation directly in the compose file. This inconsistency should be documented.

---

### Pattern 3: Health-Gated Sequential Start via wrapper.sh

**What:** The root `wrapper.sh` starts sub-projects in a defined order (`START_ORDER` array), and after each `docker compose up`, it polls every container in that project until all health checks pass. Only then does it proceed to the next project. Two specific inter-project dependencies are declared in `REPO_DEPS`: `chat_app` and `tmail_app` both require `lemonldap-ng` to be healthy before starting.

**When to use:** When service A in Project 2 depends on a service in Project 1, and Docker Compose's own `depends_on` can't cross project boundaries.

**Trade-offs:** Reliable for a local/dev POC. The polling loop (`wait_for_repo_health`) has a bug: it calls `docker compose --env-file ../.env ps -q` from the repo directory, but after `run_repo` changes directory via `cd "$dir"`, the working directory for the health check is now inside the sub-project — this part works. However, the function doesn't take a repo name parameter for its `cd` — it relies on the fact that `run_repo` already `cd`'d before calling it. This is fragile.

**Example (from wrapper.sh):**
```bash
START_ORDER=("twake_db" "twake_auth" "cozy_stack" "onlyoffice_app" "meet_app" "calendar_app" "chat_app" "tmail_app")

declare -A REPO_DEPS
REPO_DEPS=(
    ["chat_app"]="lemonldap-ng"
    ["tmail_app"]="lemonldap-ng"
)
```

**Note:** `linshare_app` is absent from `START_ORDER` in `wrapper.sh` but present in the root `docker-compose.yaml` include list. This is a contradiction — the wrapper won't start LinShare, but the root compose will.

---

### Pattern 4: Cross-Project Volume Mount for SSL Certificates

**What:** The SSL certificates generated by `twake_auth/generate-cert.sh` are referenced by bind-mount paths that cross sub-project directory boundaries. Multiple apps mount `../twake_auth/traefik/ssl/root-ca.crt` or `root-ca.pem` to trust the self-signed CA.

**When to use:** When a CA cert needs to be trusted by multiple services without duplicating it.

**Trade-offs:** Practical and avoids cert duplication. Creates an implicit hard dependency: if `twake_auth` hasn't run `generate-cert.sh` yet, any service that bind-mounts from `../twake_auth/traefik/ssl/` will fail to start with a path-not-found error. This isn't expressed in any `depends_on` or `REPO_DEPS` because it's a filesystem dependency, not a network one.

**Example (from chat_app/docker-compose.yaml):**
```yaml
volumes:
  - ../twake_auth/traefik/ssl/root-ca.crt:/usr/local/share/ca-certificates/root-ca.crt
```

**Implication for audit:** `twake_auth` MUST be started before any app that mounts its SSL files. This is implicitly handled by startup order but is never stated explicitly in documentation. A first-time deployer who tries to start apps out of order will get cryptic "path does not exist" errors.

---

### Pattern 5: Traefik Label-Based Routing

**What:** Services declare their routing rules as Docker container labels. Traefik reads these labels via the Docker socket proxy and configures routing dynamically — no static Traefik config file required for most routes.

**When to use:** Standard pattern for Traefik v2+. Services self-describe their routing without central coordination.

**Trade-offs:** Decentralized and elegant. Complex for services needing multiple routes on the same domain with priority-based matching (see `tmail_app`'s 6 different routers for `jmap.twake.local`). Label-based config is hard to read when a single container has 20+ labels.

**Example (from tmail_app/docker-compose.yml — simplified):**
```yaml
labels:
  - "traefik.http.routers.mail-backend-oidc.rule=Host(`jmap.${BASE_DOMAIN}`) && Path(`/.well-known/openid-configuration`)"
  - "traefik.http.routers.mail-backend-oidc.priority=1000"
  - "traefik.http.routers.mail-backend-oidc.service=lemonldap"
```

**Implication for audit:** `tmail_app` uses a Traefik `lemonldap` service reference that's defined in `twake_auth`. Cross-project service references require both projects to be running simultaneously. This is only valid because all share `twake-network`.

---

### Pattern 6: Patcher Container Anti-Pattern (One-Shot Init)

**What:** Both `onlyoffice_app` and `cozy_stack` include a short-lived "patcher" container (`docker:26-cli`) that runs post-deployment initialization (e.g., installing Cozy apps, applying OnlyOffice config) by `exec`-ing into the main container or calling its API. It mounts `/var/run/docker.sock` directly — not via the Docker Socket Proxy.

**Why this is risky:** Direct Docker socket access gives the container full control of the Docker daemon. It's a security concern even in local dev.

**Example (from cozy_stack/docker-compose.yml):**
```yaml
patcher-cozy:
  image: docker:26-cli
  volumes:
    - /var/run/docker.sock:/var/run/docker.sock
  restart: "no"
  entrypoint: ["/bin/sh", "/scripts/entrypoint.sh"]
```

**What to do instead (if feasible):** Init scripts via `docker-entrypoint-initdb.d` pattern, or entrypoint scripts within the main container. For this audit scope, document this as a known pattern; don't refactor application logic.

---

## Data Flow

### Deployment Flow (Build Order)

```
1. docker network create twake-network --subnet=172.27.0.0/16
        |
        v
2. wrapper.sh up -d twake_db
   [compose-wrapper.sh: envsubst users.ldif.template → users.ldif]
   [docker compose up: postgres, ldap, valkey, couchdb, mongodb, rabbitmq, cassandra, minio]
   [wait: all containers healthy]
        |
        v
3. wrapper.sh → twake_auth
   [compose-wrapper.sh: envsubst lmConf-1.json.template → lmConf-1.json]
   [compose-wrapper.sh: generate-cert.sh → traefik/ssl/*.pem *.crt *.key]
   [docker compose up: traefik (172.27.0.100), lemonldap-ng, docker-socket-proxy]
   [compose-wrapper.sh: wait up to 5min for lemonldap-ng healthy]
   [compose-wrapper.sh: docker compose restart reverse-proxy (if certs regenerated)]
        |
        v
4. wrapper.sh → cozy_stack, onlyoffice_app, meet_app, calendar_app
   [each: compose-wrapper.sh generates config, docker compose up]
   [each: wait for containers healthy]
        |
        v
5. wrapper.sh → chat_app
   [REPO_DEPS check: lemonldap-ng must be healthy]
   [compose-wrapper.sh → docker compose up: synapse-init, synapse, tom, fed, chat]
        |
        v
6. wrapper.sh → tmail_app
   [REPO_DEPS check: lemonldap-ng must be healthy]
   [compose-wrapper.sh → docker compose up: opensearch, tmail-backend, tmail-web, phpldapadmin]
```

### Request Flow (Runtime)

```
Browser → DNS (*.twake.local → 127.0.0.1) → /etc/hosts
    |
    v
Host port 443 → Traefik (reverse-proxy container, 172.27.0.100)
    |
    | [reads service routing labels via Docker Socket Proxy]
    |
    +─→ auth.twake.local → LemonLDAP (SSO login/OIDC provider)
    +─→ meet.twake.local → meet_app frontend → meet_app backend → livekit
    +─→ linshare.twake.local → linshare ui-user → backend-linshare → postgres/mongodb
    +─→ user1.twake.local → cozy-stack → CouchDB
    +─→ mail.twake.local → tmail-web → tmail-backend → cassandra/opensearch/rabbitmq
    +─→ chat.twake.local → chat (Twake Web) + synapse (Matrix) + tom (Tom Server)
    +─→ calendar.twake.local → fe-calendar → tcalendar-side-service → sabre_dav → mongodb
    +─→ onlyoffice.twake.local → onlyoffice-documentserver → postgres/rabbitmq
```

### Environment Variable Flow

```
Root .env (3 variables)
  BASE_DOMAIN=twake.local
  LDAP_BASE_DN=dc=twake,dc=local
  MAIL_DOMAIN=twake.local
    |
    | compose-wrapper.sh: source ../.env + envsubst
    |
    +─→ ldap/bootstrap/users.ldif (twake_db)
    +─→ config/lmConf-1.json (twake_auth)
    +─→ [other per-project configs]
    |
    | docker compose --env-file ../.env
    |
    +─→ ${BASE_DOMAIN} interpolated inside docker-compose.yml files
        (Traefik labels, service environment vars, extra_hosts entries)
```

---

## Scaling Considerations

This is a local-dev / POC deployment. Scale considerations are oriented toward improving robustness of the single-node deployment, not horizontal scale.

| Scale | Architecture Adjustments |
|-------|--------------------------|
| 1-developer local | Current architecture is appropriate. Shared `twake-network` + sequential start. |
| Team of 5-10 (shared server) | Add resource limits per container (`deploy.resources`). Add persistent volume backups. Consider replacing hardcoded credentials with Docker secrets. |
| Production | Replace `extra_hosts` IP-pinning with proper DNS. Replace self-signed CA with Let's Encrypt. Move secrets to Vault or Docker secrets. Add network segmentation (separate frontend/backend/db networks). |

### Scaling Priorities for This Audit

1. **First bottleneck:** The startup sequence. Cassandra needs 120s start_period; tmail-backend needs opensearch healthy first. Any missed health check causes the entire `wrapper.sh` to abort. Better health check coverage prevents "it randomly fails on first boot."

2. **Second bottleneck:** Documentation gaps. The network pre-creation, cert generation, registry login, and `/etc/hosts` setup are all undocumented or underspecified. These cause 100% of first-time deployer failures before a single container starts.

---

## Anti-Patterns

### Anti-Pattern 1: Root docker-compose.yaml Missing 4 of 9 Sub-Projects

**What people do:** Use the root `docker-compose.yaml` with `include` to start the full stack.
**Why it's wrong:** The root file only includes 5 sub-projects (cozy, meet, linshare, twake_db, twake_auth). It omits `onlyoffice_app`, `calendar_app`, `tmail_app`, `chat_app`. Running `docker compose up` from root starts an incomplete stack with no warning.
**Do this instead:** Either fix the root file to include all 9 sub-projects, or remove it and make `wrapper.sh` the single canonical entry point. Document clearly which method is authoritative.

---

### Anti-Pattern 2: Implicit File-System Dependencies Between Sub-Projects

**What people do:** Mount files from another sub-project's directory (e.g., `../twake_auth/traefik/ssl/root-ca.crt`) without declaring any dependency.
**Why it's wrong:** If `twake_auth` hasn't run yet (or `generate-cert.sh` hasn't been called), the bind-mount fails silently or produces a "path does not exist" error in Docker. There's no guard against this in the compose files.
**Do this instead:** Document the prerequisite explicitly in README. Optionally: copy certs to a shared volume that apps can mount, making the dependency auditable.

---

### Anti-Pattern 3: `linshare_app` Absent from wrapper.sh START_ORDER

**What people do:** Rely on `wrapper.sh up -d` to start all services.
**Why it's wrong:** `wrapper.sh`'s `START_ORDER` array doesn't include `linshare_app`. Running `./wrapper.sh up -d` skips LinShare entirely. LinShare only starts if using the root `docker-compose.yaml` (which has the opposite problem: it lacks 4 other apps).
**Do this instead:** Add `linshare_app` to `START_ORDER` in `wrapper.sh` at the correct position (after `twake_auth`, before `cozy_stack`, since Cozy depends on LinShare integration).

---

### Anti-Pattern 4: Hardcoded IP Address in extra_hosts

**What people do:** Pin Traefik's IP (`172.27.0.100`) in every service's `extra_hosts` for internal domain resolution.
**Why it's wrong:** If the network subnet or Traefik's IP changes, every compose file in every sub-project must be updated. This is a hidden coupling that's easy to miss.
**Do this instead:** For this POC scope, document the dependency clearly. Long-term: use a sidecar DNS resolver or Traefik's fixed IP as a documented constant that's easy to search-and-replace.

---

### Anti-Pattern 5: Inconsistent Wrapper Usage (onlyoffice_app)

**What people do:** `onlyoffice_app` has no `compose-wrapper.sh`. The README's step-by-step instructions use `docker compose --env-file ../.env up -d` directly, which is correct. But `wrapper.sh` doesn't handle this exception — it falls through to the `else` branch which also does `docker compose --env-file ../.env up`.
**Why it's confusing:** New deployers looking at all other sub-projects expect a `compose-wrapper.sh`. Absence of one is undocumented and breaks the mental model.
**Do this instead:** Either add a minimal no-op `compose-wrapper.sh` to `onlyoffice_app` for consistency, or document the exception.

---

## Integration Points

### External Services

| Service | Integration Pattern | Notes |
|---------|---------------------|-------|
| Linagora Docker Registry | `docker login docker-registry.linagora.com:5000` required | Blocks deployment for external users; images: linshare backend, all UIs |
| LiveKit (video) | Built locally via `Dockerfile.livekit` in meet_app | Not pulled from registry — custom build |
| tom server (chat backend) | Built locally from `chat_app/Dockerfile` | Requires `npm` context in chat_app directory |
| LemonLDAP OIDC | All apps that authenticate users point OIDC endpoints to `auth.twake.local` | SSO is the authentication source of truth |
| Traefik | All apps advertise their routing via Docker labels; Traefik reads via socket proxy | Traefik must be running before apps are accessible |

### Internal Boundaries

| Boundary | Communication | Notes |
|----------|---------------|-------|
| Apps ↔ PostgreSQL | Direct TCP on `twake-network` by container name `postgres` | No connection pooling (pgBouncer); each app connects directly |
| Apps ↔ LDAP | Direct TCP to `ldap` container on port 389 | No LDAPS; plaintext inside Docker network |
| Apps ↔ LemonLDAP | HTTPS via Traefik (`auth.twake.local` → 172.27.0.100) | Requires extra_hosts in each container |
| chat_app ↔ LemonLDAP | OIDC/OAuth2 for Matrix (Synapse) + Tom authentication | chat_app and tmail_app both have hard REPO_DEPS on lemonldap-ng |
| Cozy ↔ all apps | Cozy embeds LinShare, Chat, Mail, Calendar via iframes | Requires browser to trust self-signed CA; CORS and iframe security must be correctly configured |
| tmail-backend ↔ Cassandra/RabbitMQ/OpenSearch | Direct TCP connections | Cassandra has a 120s start_period — tmail will fail if started before Cassandra is fully up |

---

## Sources

- Docker Compose official documentation — Networking: https://docs.docker.com/compose/how-tos/networking/
- Docker Compose official documentation — Startup order: https://docs.docker.com/compose/how-tos/startup-order/
- Docker Compose official documentation — `include` directive: https://www.keitaro.com/insights/2025/01/13/streamline-docker-compose-with-the-include-directive/
- Sharing networks between multiple compose projects: https://blog.differentpla.net/blog/2025/03/30/docker-compose-shared-networks/
- Docker Compose `depends_on` with `condition: service_healthy`: https://docs.docker.com/reference/compose-file/services/
- envsubst scoping with single-quoted variable list: https://karandeepsingh.ca/posts/envsubst-jinja2-templating-guide/
- Direct codebase inspection: all 9 sub-project docker-compose.yml and compose-wrapper.sh files

---

*Architecture research for: Twake Workplace Docker — multi-service Docker Compose deployment*
*Researched: 2026-03-20*
