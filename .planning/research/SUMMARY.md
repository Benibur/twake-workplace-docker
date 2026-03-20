# Project Research Summary

**Project:** twake-workplace-docker deployment audit
**Domain:** Docker Compose multi-service deployment — newcomer onboarding quality audit
**Researched:** 2026-03-20
**Confidence:** HIGH

## Executive Summary

This is a brownfield audit of a 9-service-group Docker Compose stack (30+ containers) that runs the Twake Workplace platform locally: databases, auth/proxy layer, and seven application services. The "product" being built is the deployment experience itself — the goal is that a newcomer can clone the repo, follow the README once, and reach a fully functional stack. Research confirms the architecture and scripting patterns are fundamentally sound; the failures are almost entirely in documentation, consistency, and a handful of trivially-fixable bugs.

The recommended approach is a phased audit: fix the hard blockers that prevent any deployment from completing (Phase 1 prerequisites + infrastructure gaps), then fix the startup reliability issues that cause silent failures on otherwise-correct configurations (Phase 2), then improve the ongoing experience with troubleshooting guidance and health check coverage (Phase 3). The stack's existing `wrapper.sh` orchestration pattern, `envsubst` templating, and shared external network design are all correct — they just need to be completed, documented, and made consistent.

The dominant risk is that most failure modes are silent: `docker compose up` exits cleanly while the stack is incomplete. The `wrapper.sh` reports "Done!" while skipping LinShare entirely. Services start while `/etc/hosts` is not configured. Health checks pass while the CA is untrusted in the browser. Every fix must include a verification step so newcomers know whether the step actually worked. A secondary risk is private registry access for LinShare images — this cannot be resolved by documentation alone and may require an escape hatch for external users.

## Key Findings

### Recommended Stack

The stack's core tooling is modern and appropriate. The main action items are adopting Docker Compose v2 idioms that are already supported but not used: remove deprecated `version: '3.8'` fields from all compose files, use `depends_on` with `condition: service_healthy` (the infrastructure already has health checks, just not full coverage), and use DCLint to enforce consistency across 9 compose files. For TLS, replacing the manual self-signed CA workflow with `mkcert` would eliminate the most complex UX failure mode — but is a larger change that belongs in a follow-up phase.

**Core technologies:**
- `docker compose` (v2, space-separated): The maintained CLI — wrapper scripts currently use the hyphenated v1 form in some places
- DCLint (v3.0.0+): Compose-specific linter — catches style and schema violations that `docker compose config` misses
- `docker compose config`: First-pass validation — run after every compose change to catch interpolation errors
- `mkcert` (optional): Drop-in replacement for the manual `generate-cert.sh` CA workflow — eliminates browser trust setup entirely, deferred to v2
- `tecnativa/docker-socket-proxy`: Already in use for Traefik — maintain this; the patcher containers that bypass it should be documented as a known risk

**Version requirements:**
- Docker Engine 23.0+ / Docker Desktop 4.18+ minimum for `include` directive support (currently undocumented)
- Node.js 20.19.0+ if using DCLint via npm

### Expected Features

The research reframes "features" as qualities a newcomer needs to successfully deploy without help. Six items block deployment entirely (P1) and cannot be worked around; seven additional items cause friction but are survivable (P2). See `FEATURES.md` for the full prioritization matrix.

**Must have (table stakes — P1):**
- Complete `.env.example` with all 15+ variables documented — only 3 are currently listed
- SSL certificate generation as an explicit numbered README step — `generate-cert.sh` exists but is never mentioned
- System prerequisites section — Docker version, 16GB RAM minimum, 30GB disk, `openssl`, `envsubst`
- Complete root `docker-compose.yaml` — currently omits 4 of 9 service groups
- Registry access guidance — LinShare requires private Linagora registry credentials with no documented login path
- `/etc/hosts` as an explicit required step — currently buried in a "Configuration" section framed as optional

**Should have (DX differentiators — P2):**
- Health checks on all services so `wrapper.sh`'s existing health-wait logic actually functions
- Troubleshooting section per known failure mode (cert, registry, memory, deps, hosts)
- Service-specific verification URLs after each deployment step
- Idempotent network creation guard (second-run failure)
- Consistent `wrapper.sh` usage throughout README (not mixing with per-service `compose-wrapper.sh`)
- Annotated `.env.example` with variables grouped by service

**Defer (v2+ polish):**
- Preflight validation script (`preflight.sh`) — prerequisites need to be discovered through iterative deployment first
- Automated `/etc/hosts` one-liner — workable manually, OS-specific automation is brittle
- `./wrapper.sh reset` clean teardown — volume/network names need to be confirmed through deployment first

### Architecture Approach

The architecture is a three-layer Docker Compose setup (data → auth/proxy → applications) connected via a pre-created external Docker network (`twake-network`, `172.27.0.0/16`). Sub-projects are separate compose projects that communicate via shared network and cross-project bind-mounts for SSL certificates. The root `wrapper.sh` provides cross-project startup ordering and health-gating that Docker Compose's own `depends_on` cannot provide across project boundaries. This design is well-suited for a local POC and follows established multi-project Compose patterns — the issues are in execution gaps, not design.

**Major components:**
1. **Data layer (twake_db)** — PostgreSQL, MongoDB, CouchDB, OpenLDAP, Valkey, RabbitMQ, Cassandra, MinIO — must start first and be healthy before anything else
2. **Auth/proxy layer (twake_auth)** — Traefik (fixed IP 172.27.0.100) + LemonLDAP SSO — must start second; generates SSL certs and provides OIDC for all apps; takes 2-5 minutes to become healthy
3. **Application layer (7 sub-projects)** — cozy_stack, onlyoffice_app, meet_app, calendar_app, chat_app, tmail_app, linshare_app — depend on data and auth layers; chat and tmail have explicit OIDC dependency on LemonLDAP via `REPO_DEPS` in `wrapper.sh`
4. **wrapper.sh orchestrator** — root-level startup sequencer with health-polling between layers; currently has a bug (linshare_app missing from START_ORDER)
5. **compose-wrapper.sh (per project)** — pre-flight config generator using `envsubst` from templates; not present in onlyoffice_app (documented inconsistency)

### Critical Pitfalls

1. **Split brain between root compose and wrapper.sh** — `docker compose up` from root starts 5 of 9 service groups; `./wrapper.sh up -d` starts 8 of 9 (silently skips LinShare). Neither path deploys the full stack. Fix: add `linshare_app` to `wrapper.sh` START_ORDER; make root compose either complete or deprecated. This is the most dangerous pitfall because there is no error — just missing services.

2. **Private registry blocks LinShare without credentials** — Four LinShare images are in `docker-registry.linagora.com:5000`, a private registry. No login instructions exist. External users get `pull access denied` with no recovery path. Fix: document `docker login docker-registry.linagora.com:5000` as a hard prerequisite, and provide a skip-LinShare path for users without credentials.

3. **Self-signed CA not trusted causes silent iframe failures** — Cozy Stack embeds other apps via iframes. Untrusted CA causes blank iframes with no browser error. Additionally, downstream services (Synapse, OnlyOffice, LinShare) mount the CA cert at startup — if `twake_auth` hasn't run `generate-cert.sh` first, they start with an untrusted CA. Fix: cert generation must be Step 1, browser trust instructions must be OS/browser-specific, and verification (`openssl verify`) must be in the README.

4. **docker exec -it TTY failure in chat_app** — `chat_app/compose-wrapper.sh` uses `docker exec -it` which fails in any non-interactive context (CI, SSH without TTY, piped scripts). With `set -e` in the script, this aborts the entire chat_app startup. Fix: remove `-it` flags — one line change.

5. **Cassandra and OpenSearch resource exhaustion** — tmail_app requires Cassandra (8GB+ RAM) and OpenSearch (2-4GB RAM). On machines with less than 16GB total RAM, both are OOMKilled in a restart loop. Additionally, OpenSearch requires `vm.max_map_count=262144` system setting (undocumented). Fix: add system requirements section and the `sysctl` command to prerequisites.

6. **Hardcoded subnet conflicts with VPN/corporate networks** — `172.27.0.0/16` is hardcoded in network creation and all `extra_hosts` entries. Conflict with existing Docker networks or VPNs causes cryptic failures. Fix: add a network pre-flight check to README.

## Implications for Roadmap

Based on combined research, the audit naturally divides into four phases ordered by dependency: you cannot fix startup reliability without first fixing what prevents startup at all.

### Phase 1: Prerequisites and Infrastructure Gaps

**Rationale:** Five of the ten critical pitfalls manifest before a single container starts. Until these are resolved, no other improvement can be validated. This phase is all documentation and configuration fixes — zero application logic changes.

**Delivers:** A newcomer can run through a checklist and confirm their environment is ready before touching Docker.

**Addresses:**
- Complete `.env.example` with all 15+ variables (P1 feature)
- System prerequisites section with Docker version, RAM, disk, tool requirements
- Registry access guidance with login command and skip-LinShare fallback
- `/etc/hosts` as an explicit numbered step with a `ping` verification
- Docker permissions check (sudo vs docker group)
- Network pre-flight check (subnet conflict detection)
- `vm.max_map_count` sysctl for OpenSearch

**Avoids:** Pitfalls 1 (partial), 2, 4, 5, 6, 10

### Phase 2: Startup Consistency and Critical Bug Fixes

**Rationale:** After prerequisites are satisfied, the startup path itself has bugs and inconsistencies that silently produce incomplete deployments. These are code changes (not just documentation), but all are small and well-understood.

**Delivers:** `./wrapper.sh up -d` starts all 9 service groups reliably and completely.

**Addresses:**
- Add `linshare_app` to `wrapper.sh` START_ORDER (fix split-brain with root compose)
- Fix `docker exec -it` to `docker exec` in `chat_app/compose-wrapper.sh`
- Add SSL certificate generation as explicit README step and verify cert files exist before proceeding
- Remove deprecated `version: '3.8'` from all compose files
- Add idempotent network creation guard
- Consistent `wrapper.sh` usage throughout README

**Avoids:** Pitfalls 1 (complete), 3 (cert sequencing), 9

### Phase 3: Health Checks and Service Reliability

**Rationale:** `wrapper.sh` already has `wait_for_repo_health()` and `REPO_DEPS` — these only work if the underlying compose files define `healthcheck:` blocks. Most services currently lack them. Extending health check coverage makes the existing orchestration logic actually function as designed.

**Delivers:** Startup race conditions eliminated; `docker compose ps` accurately reflects service readiness.

**Addresses:**
- Health check blocks on all database and auth services
- `depends_on: condition: service_healthy` on services that currently use `condition: service_started`
- `start_period` tuned for slow-starting services (Cassandra: 120s, LemonLDAP: 120s)
- `restart: true` on app services that depend on databases

**Avoids:** Pitfall 8 (LemonLDAP timing), and the class of failures where services start before their dependencies are ready

**Uses:** Native `depends_on` + `healthcheck` patterns from STACK.md; `docker compose ps` for verification

### Phase 4: Troubleshooting Documentation and Verification Steps

**Rationale:** Once the deployment path is validated end-to-end, every blocker encountered becomes a documented failure mode. This phase converts deployment experience into durable documentation and adds verification checkpoints after each major step.

**Delivers:** A newcomer who hits a problem finds a diagnosis + fix path without external help.

**Addresses:**
- Troubleshooting section with top failure modes (cert, registry, memory, OIDC deps, hosts)
- Per-service verification URLs (what to hit, what to expect)
- Browser CA trust instructions per OS and browser
- Documentation of patcher container Docker socket exposure as known risk
- Note on `bitnamilegacy/valkey` namespace deprecation monitoring

**Avoids:** UX pitfalls documented in PITFALLS.md (wrapper naming confusion, no verification steps, unhelpful `docker ps` as only check)

### Phase Ordering Rationale

- Phase 1 must come first because all other phases require a working deployment to validate
- Phase 2 must come before Phase 3 because health checks on services that never start provide no value
- Phase 3 must come before Phase 4 because troubleshooting documentation should reflect the fixed startup path, not the broken one
- LinShare's private registry dependency (Pitfall 2) is documented in Phase 1 but cannot be fully resolved in this audit — it requires either image publishing or external credential provisioning

### Research Flags

Phases with standard patterns (skip research-phase during roadmap planning):
- **Phase 1:** Pure documentation and configuration — no novel patterns needed
- **Phase 2:** All fixes are small and code-obvious (remove `-it`, add linshare to array, remove `version:` field)
- **Phase 3:** `depends_on` + `healthcheck` patterns are well-documented in STACK.md with high confidence

Phases that may need targeted research during planning:
- **Phase 3 (health check tuning):** Specific `start_period` / `interval` / `retries` values for Cassandra 4.x, CouchDB, and OpenSearch 2.x are not confirmed — should be validated against each service's startup characteristics during implementation
- **Phase 4 (LinShare OIDC registration):** The `provider.sh` OIDC registration flow in linshare's `compose-wrapper.sh` is complex and wasn't fully analyzed — may warrant deeper review when documenting the LinShare troubleshooting path

## Confidence Assessment

| Area | Confidence | Notes |
|------|------------|-------|
| Stack | HIGH | All recommendations grounded in official Docker documentation and direct codebase inspection; DCLint and mkcert are established tools |
| Features | HIGH | Based on direct codebase inspection of all 9 compose files, wrapper scripts, README, and INTEGRATIONS.md — not inferred |
| Architecture | HIGH | Architecture research performed via actual code reading of every sub-project; patterns are observable facts, not guesses |
| Pitfalls | HIGH | All 10 critical pitfalls are reproducible from source code; none are speculative |

**Overall confidence:** HIGH

### Gaps to Address

- **LinShare registry access:** Whether external users can obtain Linagora registry credentials is unknown. If they cannot, an alternative image source or skip-LinShare documentation path is needed. This should be clarified before Phase 1 is considered complete.
- **Health check timing values:** Specific `start_period` values for Cassandra, CouchDB, and OpenSearch need empirical validation on a reference machine — the values in STACK.md (60-120s) are informed estimates, not measured values.
- **meet_app livekit build:** The commented-out `image: livekit/livekit-server:v1.8.3` reference in `meet_app` suggests switching from local build to pre-built image is possible — but whether the custom `Dockerfile.livekit` applies necessary patches needs verification before recommending the switch.
- **`bitnamilegacy/valkey` deprecation timeline:** STACK.md flags this namespace as legacy. No deprecation date is known — monitoring is recommended but no immediate action is required.

## Sources

### Primary (HIGH confidence)
- Docker Docs: Control startup order — `depends_on` conditions, native healthcheck patterns
- Docker Docs: Include directive — cross-file service references, path handling
- Docker Docs: Environment variable best practices — `.env` management
- Docker Docs: Legacy versions — `version` field obsolete in Compose v2
- Docker Docs: Compose profiles — optional service activation
- Direct codebase inspection: all 9 `docker-compose.yml` files, all `compose-wrapper.sh` files, `wrapper.sh`, `generate-cert.sh`, `README.md`, `.planning/codebase/INTEGRATIONS.md`, `.planning/codebase/CONCERNS.md`

### Secondary (MEDIUM confidence)
- GitHub: zavoloklom/docker-compose-linter (DCLint) — installation options, rules, pre-commit support
- GitHub: FiloSottile/mkcert — zero-config local CA and cert generation
- Docker Compose best practices (hackmamba, 2026) — newcomer DX patterns
- Comparable projects (Outline, Gitea) — DX quality bar reference

### Tertiary (LOW confidence)
- WebSearch: Compose v5 Go SDK — functionally identical to v2, introduces Go SDK (blog post)
- WebSearch: DCLint rules and features — author's own blog (single source)

---
*Research completed: 2026-03-20*
*Ready for roadmap: yes*
