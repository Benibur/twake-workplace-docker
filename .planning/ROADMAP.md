# Roadmap: Twake Workplace Docker — Deployment Quality Audit

## Overview

This roadmap drives a sequential, iterative deployment audit: fix prerequisites first, then deploy each service layer in dependency order, fixing every blocker as it is encountered. Every fix is validated by re-executing the documented instructions (newbie rule). The final phase consolidates cross-cutting documentation and validates end-to-end deployment quality.

## Phases

**Phase Numbering:**
- Integer phases (1, 2, 3): Planned milestone work
- Decimal phases (2.1, 2.2): Urgent insertions (marked with INSERTED)

Decimal phases appear between their surrounding integers in numeric order.

- [x] **Phase 1: Prerequisites** - System requirements, `.env`, `/etc/hosts`, and registry access documented and working (completed 2026-03-20)
- [x] **Phase 2: SSL & Network Foundation** - Certificate generation and CA trust established before any service starts (completed 2026-03-20)
- [x] **Phase 3: Database Layer** - twake_db starts cleanly and is verified healthy (completed 2026-03-22)
- [x] **Phase 4: Auth & Proxy Layer** - twake_auth starts, LemonLDAP becomes healthy, SSL certs distributed (completed 2026-03-22)
- [x] **Phase 5: Core Applications** - Meet, LinShare, OnlyOffice, and Calendar each start and are accessible (completed 2026-03-22)
- [x] **Phase 6: Remaining Applications** - TMail, Cozy Stack, and Chat start and are accessible; full stack runs together (completed 2026-03-23)
- [x] **Phase 7: Documentation & Validation Consolidation** - README is self-sufficient, troubleshooting section complete, every fix validated end-to-end (completed 2026-03-24)

## Phase Details

### Phase 1: Prerequisites
**Goal**: A newcomer can confirm their environment is ready to deploy before touching Docker
**Depends on**: Nothing (first phase)
**Requirements**: PREREQ-01, PREREQ-02, PREREQ-03, PREREQ-04
**Success Criteria** (what must be TRUE):
  1. README has a system requirements section listing Docker version, minimum RAM (16GB), disk (30GB), and required tools (openssl, envsubst, gettext)
  2. `.env.example` exists with the 3 user-facing variables documented with sensible defaults
  3. README has a grouped `/etc/hosts` copy-paste block with a `ping` verification command
  4. README documents the Docker registry login command for Linagora's private registry and includes a skip-LinShare fallback path for users without credentials
  5. A newcomer following the README can confirm every prerequisite is satisfied before running any `docker compose` command
**Plans:** 1/1 plans complete
Plans:
- [x] 01-01-PLAN.md — Create .env.example and rewrite README prerequisites section

### Phase 2: SSL & Network Foundation
**Goal**: SSL certificates are documented and the CA is trusted in the browser before any service starts; Docker network creation is documented with expected behavior
**Depends on**: Phase 1
**Requirements**: SSL-01, SSL-02
**Success Criteria** (what must be TRUE):
  1. README documents that `compose-wrapper.sh` auto-generates certs if missing (no manual `generate-cert.sh` step per user decision)
  2. README has browser-only CA trust instructions (Chrome + Firefox on Linux) that appear before any `docker compose up` step
  3. Running `openssl verify -CAfile <ca-cert> <service-cert>` returns OK after the documented certificate step
  4. The Docker network creation command is documented and the "already exists" error is explained as normal behavior
**Plans:** 1/1 plans complete
Plans:
- [x] 02-01-PLAN.md — Add SSL/CA trust section and network error documentation to README

### Phase 3: Database Layer
**Goal**: The twake_db service group starts successfully and all databases are verified healthy following only README instructions
**Depends on**: Phase 2
**Requirements**: DEPLOY-01
**Success Criteria** (what must be TRUE):
  1. `./wrapper.sh up -d twake_db` (or the documented equivalent) starts without error
  2. `docker compose ps` shows all twake_db containers as healthy (not just running)
  3. Any blocker encountered during this step is fixed in the script or config and documented in the README before re-execution
**Plans:** 1/1 plans complete
Plans:
- [x] 03-01-PLAN.md — Fix known blockers (MongoDB healthcheck, RabbitMQ start_period, Cassandra timeout), deploy twake_db, verify 8 services healthy, update README Step 1

### Phase 4: Auth & Proxy Layer
**Goal**: twake_auth starts, Traefik is proxying requests, and LemonLDAP SSO becomes healthy following only README instructions
**Depends on**: Phase 3
**Requirements**: DEPLOY-02
**Success Criteria** (what must be TRUE):
  1. `./wrapper.sh up -d twake_auth` (or the documented equivalent) starts without error
  2. Traefik dashboard is reachable at its documented URL
  3. LemonLDAP auth portal is reachable and responds to a login attempt
  4. `docker compose ps` shows all twake_auth containers as healthy after the documented wait period
  5. Any blocker encountered is fixed and documented before re-execution
**Plans:** 1/1 plans complete
Plans:
- [x] 04-01-PLAN.md — Resolve port 80 conflict, deploy twake_auth, verify 3 URLs + login, update README Step 2

### Phase 5: Core Applications
**Goal**: OnlyOffice, Meet, and Calendar each start and serve their UI following only README instructions; LinShare skip path is documented for users without registry access
**Depends on**: Phase 4
**Requirements**: DEPLOY-03, DEPLOY-04, DEPLOY-05, DEPLOY-06
**Success Criteria** (what must be TRUE):
  1. meet_app starts and the Meet UI is reachable at its documented URL
  2. linshare_app starts and the LinShare UI is reachable at its documented URL (or the skip-LinShare path is clearly documented for users without registry access)
  3. onlyoffice_app starts and OnlyOffice responds at its documented URL
  4. calendar_app starts and the Calendar UI is reachable at its documented URL
  5. Each application's deployment step has a verification URL in the README
**Plans:** 2/2 plans complete
Plans:
- [x] 05-01-PLAN.md — Create OnlyOffice compose-wrapper.sh, deploy OnlyOffice, rewrite README Steps 3-6 with correct order and LinShare skip
- [x] 05-02-PLAN.md — Deploy Meet and Calendar, verify all 3 core apps accessible in browser

### Phase 6: Remaining Applications
**Goal**: TMail, Cozy Stack, and Chat start and are accessible; the full stack runs together without port conflicts or resource exhaustion
**Depends on**: Phase 5
**Requirements**: DEPLOY-07, DEPLOY-08, DEPLOY-09, DEPLOY-10
**Success Criteria** (what must be TRUE):
  1. tmail_app starts (Cassandra and OpenSearch are healthy) and TMail is reachable at its documented URL
  2. cozy_stack starts and the Cozy interface is reachable; embedded iframes from other services are visible (not blank)
  3. chat_app starts without the `docker exec -it` TTY failure and the Chat UI is reachable
  4. `./wrapper.sh up -d` starts all 9 service groups (including linshare_app) without silent omissions
  5. `docker compose ps` across all projects shows no containers in a crash-restart loop
**Plans:** 2/2 plans complete
Plans:
- [x] 06-01-PLAN.md — Fix wrapper.sh (add linshare_app) and chat -it bug, deploy TMail, rewrite README Step 7
- [x] 06-02-PLAN.md — Deploy Cozy Stack and Chat, rewrite README Steps 8-9, verify full stack in browser

### Phase 7: Documentation & Validation Consolidation
**Goal**: The README is self-sufficient end-to-end; every fix is validated by re-executing documented instructions; a troubleshooting section covers all encountered failure modes
**Depends on**: Phase 6
**Requirements**: DOC-01, DOC-02, DOC-03, INFRA-01, INFRA-02
**Success Criteria** (what must be TRUE):
  1. README can be followed from scratch by a newcomer without consulting any external source or asking for help
  2. Every deployment step has a verification command so a newcomer knows whether the step succeeded before proceeding
  3. Troubleshooting section documents at minimum: cert trust failures, private registry access denied, memory exhaustion (OpenSearch/Cassandra), OIDC dependency failures, and `/etc/hosts` misconfiguration
  4. Every infrastructure fix made during Phases 1-6 has been re-validated by executing only the documented instructions (newbie rule confirmed)
  5. All fixes are committed together: script/config changes paired with their README documentation
**Plans:** 2/2 plans complete
Plans:
- [x] 07-01-PLAN.md — Fix README gaps (/etc/hosts one-per-line, troubleshooting section, Step 5 verification) and create AUDIT-REPORT.md
- [x] 07-02-PLAN.md — Clean redeploy from scratch following only README instructions, human verification

## Progress

**Execution Order:**
Phases execute sequentially in numeric order: 1 -> 2 -> 3 -> 4 -> 5 -> 6 -> 7

| Phase | Plans Complete | Status | Completed |
|-------|----------------|--------|-----------|
| 1. Prerequisites | 1/1 | Complete   | 2026-03-20 |
| 2. SSL & Network Foundation | 1/1 | Complete   | 2026-03-20 |
| 3. Database Layer | 1/1 | Complete   | 2026-03-22 |
| 4. Auth & Proxy Layer | 1/1 | Complete   | 2026-03-22 |
| 5. Core Applications | 2/2 | Complete   | 2026-03-23 |
| 6. Remaining Applications | 2/2 | Complete   | 2026-03-23 |
| 7. Documentation & Validation Consolidation | 2/2 | Complete   | 2026-03-24 |
