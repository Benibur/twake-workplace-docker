# Feature Research

**Domain:** Docker Compose multi-service project — newcomer onboarding quality audit
**Researched:** 2026-03-20
**Confidence:** HIGH (grounded in direct codebase inspection + official Docker docs + community sources)

---

## Project Context

This is a brownfield audit of `twake-workplace-docker`: a 9-service Docker Compose stack (5 databases,
2 auth/proxy services, 9+ application services) that must be deployable by a first-time user following
only the README. The audit surfaces what's missing and fixes it iteratively.

The "product" is not a user-facing app — it's the **deployment experience itself**. Features here mean
qualities a newcomer would need to successfully deploy without help.

---

## Feature Landscape

### Table Stakes (Users Expect These)

Features a newcomer assumes exist in any serious Docker Compose project. Their absence causes immediate
failure or confusion — not just inconvenience.

| Feature | Why Expected | Complexity | Notes |
|---------|--------------|------------|-------|
| Complete docker-compose.yaml (all services included) | Any multi-service project should have a single file that starts everything | LOW | Root `docker-compose.yaml` currently only includes 5 of 9 services — onlyoffice, calendar, tmail, chat are missing. This is a critical gap. |
| `.env.example` with every required variable documented | Standard practice — newcomers copy example, fill in values, done | LOW | The `.env` only has 3 variables (`BASE_DOMAIN`, `LDAP_BASE_DN`, `MAIL_DOMAIN`) but INTEGRATIONS.md shows ~15+ required vars (POSTGRES_USER, MONGO credentials, CASSANDRA, VALKEY, COUCHDB, MINIO, etc.) that wrapper scripts expect |
| System prerequisites listed (Docker version, RAM, disk) | Nobody guesses hardware requirements | LOW | README currently only says "Docker and Docker Compose installed" — no versions, no RAM/CPU/disk minimums for a 9-service stack |
| `/etc/hosts` setup that is copy-paste ready | 40+ hostnames must be added; a block to copy-paste is the minimum | LOW | README has the block but it's not framed as a required step — it reads like optional config |
| Clear startup sequence with ordering rationale | 9 interdependent services imply order; newcomers need to know why | LOW | Wrapper script has correct order but README deployment steps are inconsistent: `wrapper.sh up -d` vs `compose-wrapper.sh` per-directory, and Step 5 (OnlyOffice) uses raw `docker compose` not `compose-wrapper.sh` |
| SSL certificate generation instructions | Stack uses HTTPS everywhere; no certs = nothing works | MEDIUM | `generate-cert.sh` exists in `twake_auth/` but README never mentions it — users find a "Certificates expected in `twake_auth/traefik/ssl/`" note with no generation path |
| CA trust instructions (system + browser) | Self-signed CA blocks iframes in Cozy Stack — the README says so | LOW | README explains the problem but the trust step is buried in "Quick Start Guide" after deployment, not before it |
| Registry access requirements documented | Private images fail silently without login | LOW | README says "you need to be logged in to Linagora Docker registry" — but doesn't say how, what the registry URL is, or what to do if you can't access it |
| Wrapper script usage clarified (wrapper.sh vs compose-wrapper.sh) | Two scripts with similar names, different purposes causes confusion | LOW | `wrapper.sh` is the root orchestrator; `compose-wrapper.sh` is per-service. README mixes them without explaining the relationship |

### Differentiators (What Makes Great DX)

Features that go beyond "not broken" — they make the experience genuinely good for a newcomer.

| Feature | Value Proposition | Complexity | Notes |
|---------|-------------------|------------|-------|
| Health checks on all services with `depends_on: condition: service_healthy` | Eliminates "started but not ready" race conditions that silently break startup | MEDIUM | `wrapper.sh` already has a `wait_for_repo_health()` helper and `REPO_DEPS` map — but individual service health checks in docker-compose files are incomplete or absent for most services. The pattern exists; coverage needs extending. |
| Automated `/etc/hosts` setup script | Removes a manual error-prone step (40+ hostnames) | LOW | The hosts block is in the README. A one-liner `sudo tee -a /etc/hosts` script or explicit command makes it idempotent and foolproof |
| Preflight validation script | Checks prerequisites before `docker compose up` fails cryptically | MEDIUM | A `preflight.sh` that checks: Docker version, available RAM, free disk, network exists, registry reachable, `.env` has required vars — turns silent failures into clear error messages |
| Troubleshooting section with common failure patterns | Newcomers hit the same 5-6 errors; documenting them saves repeated frustration | LOW | Each service has distinct failure modes: LemonLDAP health timeout, PostgreSQL init order, LinShare registry 403, cert not trusted. A per-failure diagnosis + fix guide dramatically reduces support burden. |
| Service-by-service verification steps | Knowing which URL to hit to confirm each service is alive | LOW | README only says `docker ps`. Adding "after step N, verify X at URL Y" creates checkpoints that locate problems early |
| Consistent wrapper script usage across all steps | README deployment steps should use only `wrapper.sh` or only explain `compose-wrapper.sh` — not both | LOW | Currently Step 1-4 use `compose-wrapper.sh` directly while Steps 5+ are inconsistent. `wrapper.sh` already handles all services — README should just use it |
| Annotated `.env` file | Every variable has a comment explaining purpose and acceptable values | LOW | The current `.env` has 3 lines with no comments. An annotated `.env.example` with every variable grouped by service prevents "what does this do?" confusion |
| Idempotent setup (re-run safely) | If partial setup fails, user should be able to re-run without manual cleanup | MEDIUM | `generate-cert.sh` overwrites safely; `envsubst` templates are idempotent. Docker network creation fails if network exists — needs a guard (`docker network ls | grep twake-network || docker network create ...`) |
| Single-command "nuke and restart" | When things go wrong, newcomers want a clean slate without knowing volume/network names | LOW | A `./wrapper.sh reset` that stops all, removes volumes, removes network, and explains what was cleared |

### Anti-Features (Commonly Requested, Often Problematic)

Features that seem helpful but create maintenance burden or undermine the audit's core goals.

| Feature | Why Requested | Why Problematic | Alternative |
|---------|---------------|-----------------|-------------|
| Docker Compose `profiles:` to conditionally start services | "Let users start just the services they need" | This stack has mandatory inter-service dependencies (auth before apps, databases before everything). Profiles suggesting optional services when none actually are optional misleads newcomers about what's required. | Document startup order clearly. Let `wrapper.sh` accept a target repo to start individual services when intentional. |
| `docker-compose.override.yml` for environment differences | "Separate dev and prod config" | This is a dev/POC-only stack. Introducing override files adds complexity that obscures which config is active — exactly the opposite of what a newcomer needs. | Use a single `.env` with clearly commented variables. |
| Secrets management (Docker secrets, Vault) | "Credentials shouldn't be in `.env`" | The README explicitly positions this as a POC. Introducing Docker secrets changes how containers receive env vars and would require updating every service's compose file — well outside audit scope. | Use `.env` with a clear comment that production deployments should use secrets management. Document this limitation explicitly. |
| Automated browser CA trust | "Skip the manual step" | CA trust must be system-level on the deployer's machine. Automating this requires root access and OS-specific logic (Ubuntu vs Fedora vs macOS). Scripting it creates a trust surface that varies per OS and can silently fail. | Provide explicit per-OS instructions (Ubuntu: `update-ca-certificates`, Firefox: about:preferences#privacy). |
| Health check dashboards / monitoring UI | "Show me all service statuses in one place" | `docker compose ps` and `docker ps` already provide this. Adding Portainer or a status page is infrastructure-on-top-of-infrastructure — scope creep for an audit project. | Add `docker compose ps --format table` to the verification step; add service-specific URL checks. |
| Automatic `/etc/hosts` via DNS (dnsmasq, systemd-resolved) | "Eliminate manual hosts file management" | Requires system daemon configuration, varies by distro, and is irreversible without cleanup steps. For a POC, this is far heavier than the problem it solves. | Provide a simple `sudo tee -a /etc/hosts` one-liner in the README. |

---

## Feature Dependencies

```
[Complete .env.example]
    └──required-by──> [SSL Certificate Generation]
                          └──required-by──> [Browser CA Trust]
                                                └──required-by──> [Cozy Stack iframe loading]

[Docker network created]
    └──required-by──> [Any service startup]

[Databases healthy]
    └──required-by──> [Auth layer (LemonLDAP)]
                          └──required-by──> [chat_app] (REPO_DEPS in wrapper.sh)
                          └──required-by──> [tmail_app] (REPO_DEPS in wrapper.sh)
                              └──required-by──> [Full stack verification]

[Registry access confirmed]
    └──required-by──> [LinShare image pull]
                          └──required-by──> [LinShare service startup]

[/etc/hosts configured]
    └──required-by──> [Browser access to any *.twake.local service]

[Health checks on services]
    └──enhances──> [depends_on: condition: service_healthy]
                       └──enhances──> [Reliable startup order without wrapper.sh polling]

[Preflight validation]
    └──enhances──> [All setup steps] (catches problems before they manifest as cryptic errors)
```

### Dependency Notes

- **CA trust requires cert generation**: The `generate-cert.sh` script must run before any browser access. README must sequence this before "Start Services."
- **Network creation requires documentation**: `docker network create twake-network` is Step 1 in the README but has no guard against already-existing networks — second run fails.
- **Health checks require service-level healthcheck blocks**: `wrapper.sh`'s `wait_for_repo_health()` only works if the underlying `docker-compose.yml` files define `healthcheck:` blocks — most currently don't.
- **`.env.example` completeness depends on integration audit**: The INTEGRATIONS.md codebase file shows ~15 credential variables not in the current `.env`. The example file must enumerate all of them.
- **Consistent wrapper usage depends on README rewrite**: Differentiator "consistent wrapper script usage" requires identifying all inconsistencies first (onlyoffice uses raw `docker compose` instead of `compose-wrapper.sh`).

---

## MVP Definition

### Launch With (v1) — Audit Phase 1

Minimum required for a newcomer to successfully reach `docker ps` showing all services running.

- [ ] **Complete `.env.example`** — Document all 15+ variables with inline comments grouped by service. Without this, newcomers hit auth failures and image pull errors with no diagnosis path.
- [ ] **SSL certificate generation step in README** — Add `cd twake_auth && ./generate-cert.sh` as an explicit numbered step before service startup. No certs = no HTTPS = nothing accessible.
- [ ] **System prerequisites section** — Docker 24+, Docker Compose v2, minimum 16GB RAM, 20GB disk, `openssl` and `envsubst` installed. These are silent assumptions today.
- [ ] **Complete root docker-compose.yaml** — Add the 4 missing services (onlyoffice, calendar, tmail, chat). The file currently only includes 5 of 9.
- [ ] **Registry access guidance** — Document the Linagora registry URL, how to authenticate, and what images are private. Provide a workaround path or note which services will fail for external users.
- [ ] **`/etc/hosts` as an explicit required step** — Move from "Configuration" section to a numbered step in "Deployment Instructions." Frame it as required, not optional.

### Add After Validation (v1.x) — Audit Phase 2

Add once the basic deployment path is validated end-to-end.

- [ ] **Health checks on all services** — Extend `healthcheck:` blocks to all database and auth services so `wrapper.sh`'s existing health-wait logic actually works. Trigger: when startup race conditions cause failures during validation runs.
- [ ] **Troubleshooting section** — Capture each blocker found during iterative deployment as a documented failure mode + fix. Trigger: each blocker encountered during audit.
- [ ] **Service verification URLs** — After each deployment step, add a "verify" sub-step with the URL and expected response. Trigger: when sequential validation reveals at which step things break.
- [ ] **Idempotent network creation** — Replace `docker network create twake-network` with a guard that's safe to re-run. Trigger: second deployment attempt after partial failure.

### Future Consideration (v2+) — Post-Audit Polish

Defer until core deployment is proven stable.

- [ ] **Preflight validation script** — A `preflight.sh` that checks all prerequisites and outputs a pass/fail report. Deferred because: the prerequisites themselves need to be discovered through iterative deployment first.
- [ ] **Automated `/etc/hosts` setup** — A one-liner command or script to append the hosts block. Deferred because: manual step is workable and automating it risks OS-specific brittleness.
- [ ] **`./wrapper.sh reset` clean-slate command** — Full teardown including volumes and network. Deferred because: volume/network names need to be confirmed through deployment first.

---

## Feature Prioritization Matrix

| Feature | User Value | Implementation Cost | Priority |
|---------|------------|---------------------|----------|
| Complete `.env.example` with all variables | HIGH | LOW | P1 |
| SSL cert generation in README (explicit step) | HIGH | LOW | P1 |
| System prerequisites section | HIGH | LOW | P1 |
| Complete root `docker-compose.yaml` (add 4 services) | HIGH | LOW | P1 |
| Registry access guidance + workarounds | HIGH | LOW | P1 |
| `/etc/hosts` as explicit numbered step | HIGH | LOW | P1 |
| Consistent `wrapper.sh` usage across README steps | MEDIUM | LOW | P2 |
| Health checks on all docker-compose services | HIGH | MEDIUM | P2 |
| Troubleshooting section (per blocker encountered) | HIGH | LOW | P2 |
| Service verification URLs per step | MEDIUM | LOW | P2 |
| Idempotent docker network creation | MEDIUM | LOW | P2 |
| Preflight validation script | MEDIUM | MEDIUM | P3 |
| Automated `/etc/hosts` one-liner | LOW | LOW | P3 |
| `./wrapper.sh reset` clean teardown | LOW | LOW | P3 |
| Annotated `.env` variable grouping and comments | MEDIUM | LOW | P2 |

**Priority key:**
- P1: Must have — newcomer cannot deploy without this
- P2: Should have — newcomer hits friction without this but can work around it
- P3: Nice to have — polish that improves experience after core path works

---

## Competitor Feature Analysis

Comparable projects with strong newcomer DX (reference for quality bar):

| Feature | Outline (wiki) | Gitea | Our Current State | Target State |
|---------|----------------|-------|-------------------|--------------|
| `.env.example` | Every variable documented with description | Every variable with defaults | 3 variables, no docs | All variables, commented, grouped |
| Startup script | Single `./start.sh` | Single `docker compose up` | Two scripts (`wrapper.sh`, `compose-wrapper.sh`) with unclear relationship | README uses only `wrapper.sh`, explains what `compose-wrapper.sh` is |
| Troubleshooting | Dedicated wiki section per common error | GitHub Discussions FAQ | None | Section per known blocker with diagnosis + fix |
| Prerequisites | Version table (Docker, node, OS) | Explicit Docker Compose version | "Docker and Docker Compose installed" | Version table + RAM/disk minimums |
| Verification step | "Visit http://... and see login page" | "Check http://localhost:3000" | "Run `docker ps`" | Per-service URL + expected response |
| SSL / CA trust | mkcert auto-install | HTTP-only dev mode | Manual cert gen + manual CA trust | Scripted cert gen + per-OS trust instructions |

---

## Sources

- [Docker Compose best practices — official docs](https://docs.docker.com/compose/how-tos/environment-variables/best-practices/)
- [Set environment variables in Docker Compose](https://docs.docker.com/compose/how-tos/environment-variables/set-environment-variables/)
- [Control startup order — Docker Compose](https://docs.docker.com/compose/how-tos/startup-order/)
- [Docker Compose health checks (oneuptime)](https://oneuptime.com/blog/post/2026-01-30-docker-compose-health-checks/view)
- [depends_on with healthcheck (oneuptime)](https://oneuptime.com/blog/post/2026-01-16-docker-compose-depends-on-healthcheck/view)
- [Docker Compose best practices (hackmamba, 2026)](https://hackmamba.io/engineering/best-practices-when-using-docker-compose/)
- [Docker Compose for local development (dev.to)](https://dev.to/teguh_coding/docker-compose-for-local-development-the-setup-that-makes-your-team-hate-excuses-3mjg)
- Direct codebase analysis: `wrapper.sh`, `twake_auth/generate-cert.sh`, `.env`, `README.md`, `.planning/codebase/INTEGRATIONS.md`

---

*Feature research for: twake-workplace-docker deployment quality audit*
*Researched: 2026-03-20*
