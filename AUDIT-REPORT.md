# Twake Workplace Docker — Deployment Audit Report

**Audit period:** 2026-03-20 to 2026-03-23
**Phases completed:** 7 (Prerequisites through Documentation and Validation Consolidation)
**Core principle:** A newcomer must be able to deploy the entire Twake Workplace stack by following the README alone, without prior knowledge of the codebase or its internals.

> **Post-audit update (2026-04-16):** Upstream commit `6743d0f` (merged 2026-04-08) switched LinShare images from the private registry `docker-registry.linagora.com:5000` to public Docker Hub (`linagora/linshare-*`). After rebasing on upstream `main`, the "LinShare skip path" findings in sections 4 (rows 68, 73) and Appendix (PREREQ-04) are obsolete — LinShare is now deployable by any user, the skip path and registry login documentation have been removed from the README. Upstream also added a Synapse `homeserver.yaml` copy fix to `chat_app/compose-wrapper.sh` (separate from the `-it` → `-i` TTY fix documented in section 1).

## Summary

Nine service groups were audited by following the README from a clean state: prerequisites, SSL/network, databases (twake_db), auth/proxy (twake_auth), OnlyOffice, Meet, LinShare, Calendar, TMail, Cozy Stack, and Chat. Four runtime bugs were fixed (MongoDB healthcheck quoting, LIVEKIT_API_URL self-reference, chat TTY flag, and LDAP template placeholders), three configuration changes were made to address startup timing and port conflicts, two infrastructure gaps were closed (missing OnlyOffice wrapper and missing linshare_app registration), and eleven README improvements were applied across all deployment phases. The full stack reaches 34 containers with no crash loops.

---

## 1. Bugs Fixed

Notable code modifications that changed runtime behavior.

> **Notable fix — chat `-it` TTY bug:** `chat_app/compose-wrapper.sh` used `docker exec -it` which
> requires a TTY. This fails silently in non-interactive shell environments (CI, automation,
> scripted deployments). Changed to `docker exec -i`. The `-t` flag should only be present when
> stdin is a terminal. This is a correctness fix, not a style change.

| Bug | File | Phase | Fix | Commit |
|-----|------|-------|-----|--------|
| MongoDB healthcheck `quit()` treated as string literal — outer single-quote quoting in exec-form YAML made `--eval` value a string, not executable JS | `twake_db/docker-compose.yml` | 03 | Removed outer single quotes from `--eval` argument so `quit()` executes as JavaScript | `9314fc2` |
| `users.ldif` contained template placeholders instead of actual LDAP base DNs — blocked SSO login for all users | `twake_db/ldap/bootstrap/users.ldif` | 04 | Substituted template variables with correct LDAP base DNs matching project domain config | `f18e28a` |
| `LIVEKIT_API_URL` pointed to `localhost:7880` — localhost in container context refers to the container itself, not the livekit service | `meet_app/docker-compose.yml` | 05 | Changed `http://localhost:7880` to `http://livekit:7880` (Docker service DNS name) | `35c3a3c` |
| `chat_app/compose-wrapper.sh` used `docker exec -it` — `-t` requires a TTY; fails silently in non-interactive shells | `chat_app/compose-wrapper.sh` | 06 | Removed `-t` flag → `docker exec -i` | `07ce449` |

---

## 2. Configuration Changes

Tuning changes to timing, ports, or environment variables.

| Change | File | Phase | Reason | Commit |
|--------|------|-------|--------|--------|
| `wrapper.sh` `max_attempts` doubled from 40 to 80 (ceiling raised from 120s to 240s) | `wrapper.sh` | 03 | Cassandra `start_period` is 120s; at 40 attempts the wrapper timed out before Docker began health-checking | `9314fc2` |
| RabbitMQ `start_period: 15s` added to healthcheck | `twake_db/docker-compose.yml` | 03 | Entrypoint performs a stop+restart during initialization; without `start_period`, 3 retries at 3s interval exhaust in 9s before RabbitMQ is ready | `9314fc2` |
| Traefik ports made configurable via `.env` (`TRAEFIK_HTTP_PORT`, `TRAEFIK_HTTPS_PORT`) | `twake_auth/docker-compose.yml` | 04 | Port 80/443 conflict resolution (Option B) requires changing host-side ports without editing the compose file directly | `f18e28a` |

---

## 3. Infrastructure Completeness

New files and missing registrations added to make the stack coherent.

| Addition | File | Phase | Reason | Commit |
|----------|------|-------|--------|--------|
| `onlyoffice_app/compose-wrapper.sh` created (NEW FILE) | `onlyoffice_app/compose-wrapper.sh` | 05 | OnlyOffice was the only service group without a `compose-wrapper.sh`; inconsistent with all other groups which use `compose-wrapper.sh` + `wrapper.sh` delegation | `c0f3f40` |
| `linshare_app` added to `wrapper.sh` REPOS, START_ORDER, and STOP_ORDER | `wrapper.sh` | 06 | `linshare_app` was silently omitted from all three arrays — `./wrapper.sh up -d linshare_app` would fail silently without any error message | `07ce449` |

---

## 4. Documentation Improvements

README sections added, rewritten, or reorganized. All changes follow the newcomer rule: no prior knowledge of the codebase should be required to follow the instructions.

| Improvement | File | Phase | What Changed |
|------------|------|-------|-------------|
| Prerequisites section rewritten from a 4-line stub to a 7-subsection guide | `README.md` | 01 | Added system requirements table (Docker, RAM, disk, CPU, openssl, envsubst), kernel config, sudo requirements, /etc/hosts, and registry access |
| `.env.example` created with 3-variable config and inline comments | `.env.example` | 01 | File did not exist; created with `BASE_DOMAIN`, `LDAP_BASE_DN`, and `MAIL_DOMAIN` plus explanatory comments on POC credential design |
| SSL Certificates & CA Trust section added before any `docker compose up` | `README.md` | 02 | Was placed in Quick Start (post-deploy); moved to pre-deploy so CA trust is completed before HTTPS URLs are first accessed |
| Docker network "already exists" error documented as expected on re-run | `README.md` | 02 | Users see what looks like a failure on subsequent runs; error is now explained as normal idempotency behavior |
| README Steps 1-9 fully rewritten to `./wrapper.sh up -d <app>` pattern | `README.md` | 03–06 | Original README had wrong commands (e.g. `cd twake_auth && ./compose-wrapper.sh`), no wait times, no verification commands; each step now includes command + expected wait + `docker compose ps` verification + verification URL |
| Port conflict documentation added to Step 2 (Options A and B) | `README.md` | 04 | Port 80 conflict was a blocking deployment failure; now documented with two resolution paths and specific commands |
| CA trust reminder added to Step 2 | `README.md` | 04 | Browser verification requires CA trust; easy to forget; reminder prevents `NET::ERR_CERT_AUTHORITY_INVALID` at the first HTTPS step |
| Login redirect to `user1-home.twake.local` documented as expected at Step 2 | `README.md` | 04 | Without this note, the redirect looks like a misconfiguration (Cozy Stack is not started until Step 8) |
| LinShare step marked Optional with explicit skip path | `README.md` | 05 | External users without Linagora credentials were blocked at this step; skip path now has equal visual weight |
| `patcher-cozy` Exited(0) documented as expected terminal state | `README.md` | 06 | Container exit looks like a failure to newcomers; documented as correct run-once init behavior |
| Chat first-run 5-15 minute build time documented prominently | `README.md` | 06 | Two Docker images (tom and fed) are built from source on first run; undocumented wait looks like a hang |
| `/etc/hosts` block reformatted to one hostname per line with service group comments | `README.md` | 07 | Multi-hostname lines break when copy-pasted from rendered Markdown; one-per-line eliminates silent truncation |
| Step 5 (LinShare) `docker compose ps` verification command added | `README.md` | 07 | Step 5 lacked the `ps` verification command present in all other steps |
| Verify Deployment table annotated with LinShare skip note | `README.md` | 07 | Table had no annotation for LinShare; users who skipped Step 5 would see an unexplained 502 at `linshare.twake.local` |
| Troubleshooting section added covering 6 common failure modes | `README.md` | 07 | No troubleshooting section existed; 6 topics drawn from real failures encountered during Phases 1-6 |

---

## 5. Findings Not Resolved

Known issues deferred to future work. None of these block the current deployment.

| Finding | Status | Future Path |
|---------|--------|------------|
| Interactive deployment script (`deploy.sh`) that orchestrates all 9 service groups in sequence | Deferred to v2 | DX future milestone — out of audit scope |
| Automated port conflict detection before `./wrapper.sh up -d twake_auth` | Deferred to v2 | DX-02 future milestone |
| Prerequisite check script (`check-prereqs.sh`) to validate environment before deployment | Deferred to v2 | DX-01 future milestone |
| SSO session conflict when testing multiple apps in the same browser session (OIDC state cookie) | Documented in troubleshooting (Phase 7); no config fix possible | Known multi-app OIDC behavior; use incognito/private window per app |

---

## Appendix: Requirement Coverage

All 18 v1 requirements and their completion status as of Phase 7 Plan 01.

| Requirement | Description | Phase | Status |
|-------------|-------------|-------|--------|
| PREREQ-01 | README documents system requirements (Docker version, RAM 16GB+, disk space, vm.max_map_count) | Phase 1 | Complete |
| PREREQ-02 | A working `.env.example` is provided with all required variables documented and sensible defaults | Phase 1 | Complete |
| PREREQ-03 | An automated script or clear copy-paste block configures all `/etc/hosts` entries | Phase 1, 7 | Complete |
| PREREQ-04 | Docker registry access requirements are documented (how to login, or public alternatives) | Phase 1 | Complete |
| SSL-01 | README documents when and how SSL certificates are generated (which script, which step) | Phase 2 | Complete |
| SSL-02 | CA trust instructions (OS + browser) appear BEFORE any service startup steps | Phase 2 | Complete |
| DOC-01 | README is rewritten as a self-sufficient deployment guide for first-time users | Phase 1–7 | Complete |
| DOC-02 | A troubleshooting section covers common deployment failures and fixes | Phase 7 | Complete |
| DOC-03 | Each deployment step includes a verification command to confirm success before proceeding | Phase 3–7 | Complete |
| DEPLOY-01 | Database layer (twake_db) starts successfully following only README instructions | Phase 3 | Complete |
| DEPLOY-02 | Auth & proxy layer (twake_auth) starts successfully following only README instructions | Phase 4 | Complete |
| DEPLOY-03 | Meet application starts and is accessible following only README instructions | Phase 5 | Complete |
| DEPLOY-04 | LinShare application starts and is accessible following only README instructions | Phase 5 | Complete |
| DEPLOY-05 | OnlyOffice application starts and is accessible following only README instructions | Phase 5 | Complete |
| DEPLOY-06 | Calendar application starts and is accessible following only README instructions | Phase 5 | Complete |
| DEPLOY-07 | TMail application starts and is accessible following only README instructions | Phase 6 | Complete |
| DEPLOY-08 | Cozy Stack starts and is accessible following only README instructions | Phase 6 | Complete |
| DEPLOY-09 | Chat application starts and is accessible following only README instructions | Phase 6 | Complete |
| DEPLOY-10 | Full stack runs together without port conflicts or resource exhaustion | Phase 6 | Complete |
| INFRA-01 | All blockers discovered during deployment are fixed in scripts/config AND documented in README | Phase 7 | Complete |
| INFRA-02 | Every fix is validated by re-executing the documented instructions (newbie rule) | Phase 7 | Pending — clean redeploy (Phase 7 Plan 02) |
