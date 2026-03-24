# Requirements: Twake Workplace Docker — Deployment Quality Audit

**Defined:** 2026-03-20
**Core Value:** A newcomer must be able to deploy the entire Twake Workplace stack by following the README alone

## v1 Requirements

Requirements for the audit. Phases map to README deployment steps. Infrastructure fixes emerge and are validated during each deployment step.

### Prerequisites

- [x] **PREREQ-01**: README documents system requirements (Docker version, RAM 16GB+, disk space, vm.max_map_count)
- [x] **PREREQ-02**: A working `.env.example` is provided with all required variables documented and sensible defaults
- [x] **PREREQ-03**: An automated script or clear copy-paste block configures all `/etc/hosts` entries
- [x] **PREREQ-04**: Docker registry access requirements are documented (how to login, or public alternatives)

### SSL & Certificates

- [x] **SSL-01**: README documents when and how SSL certificates are generated (which script, which step)
- [x] **SSL-02**: CA trust instructions (OS + browser) appear BEFORE any service startup steps

### Documentation

- [x] **DOC-01**: README is rewritten as a self-sufficient deployment guide for first-time users
- [x] **DOC-02**: A troubleshooting section covers common deployment failures and fixes
- [x] **DOC-03**: Each deployment step includes a verification command to confirm success before proceeding

### Deployment Validation

- [x] **DEPLOY-01**: Database layer (twake_db) starts successfully following only README instructions
- [x] **DEPLOY-02**: Auth & proxy layer (twake_auth) starts successfully following only README instructions
- [x] **DEPLOY-03**: Meet application starts and is accessible following only README instructions
- [x] **DEPLOY-04**: LinShare application starts and is accessible following only README instructions
- [x] **DEPLOY-05**: OnlyOffice application starts and is accessible following only README instructions
- [x] **DEPLOY-06**: Calendar application starts and is accessible following only README instructions
- [x] **DEPLOY-07**: TMail application starts and is accessible following only README instructions
- [x] **DEPLOY-08**: Cozy Stack starts and is accessible following only README instructions
- [x] **DEPLOY-09**: Chat application starts and is accessible following only README instructions
- [x] **DEPLOY-10**: Full stack runs together without port conflicts or resource exhaustion

### Infrastructure Fixes (Discovered During Deployment)

- [x] **INFRA-01**: All blockers discovered during deployment are fixed in scripts/config AND documented in README
- [x] **INFRA-02**: Every fix is validated by re-executing the documented instructions (newbie rule)

## v2 Requirements

Deferred to future work. Tracked but not in current scope.

### Developer Experience

- **DX-01**: Prerequisite check script (`check-prereqs.sh`) validates environment before deployment
- **DX-02**: Port conflict detection script warns about already-used ports
- **DX-03**: Health check dashboard or status command shows all services health at a glance
- **DX-04**: `docker compose profiles` for optional services (run subset of stack)

## Out of Scope

| Feature | Reason |
|---------|--------|
| Application code changes | Audit scope is infra/config/docs only |
| Production deployment | Local/dev deployment only |
| Adding new services | Audit and improve what exists |
| CI/CD pipeline | Not part of deployment quality audit |
| Kubernetes migration | Different deployment model entirely |

## Traceability

| Requirement | Phase | Status |
|-------------|-------|--------|
| PREREQ-01 | Phase 1 — Prerequisites | Complete |
| PREREQ-02 | Phase 1 — Prerequisites | Complete |
| PREREQ-03 | Phase 1 — Prerequisites | Complete |
| PREREQ-04 | Phase 1 — Prerequisites | Complete |
| SSL-01 | Phase 2 — SSL & Network Foundation | Complete |
| SSL-02 | Phase 2 — SSL & Network Foundation | Complete |
| DEPLOY-01 | Phase 3 — Database Layer | Complete |
| DEPLOY-02 | Phase 4 — Auth & Proxy Layer | Complete |
| DEPLOY-03 | Phase 5 — Core Applications | Complete |
| DEPLOY-04 | Phase 5 — Core Applications | Complete |
| DEPLOY-05 | Phase 5 — Core Applications | Complete |
| DEPLOY-06 | Phase 5 — Core Applications | Complete |
| DEPLOY-07 | Phase 6 — Remaining Applications | Complete |
| DEPLOY-08 | Phase 6 — Remaining Applications | Complete |
| DEPLOY-09 | Phase 6 — Remaining Applications | Complete |
| DEPLOY-10 | Phase 6 — Remaining Applications | Complete |
| DOC-01 | Phase 7 — Documentation & Validation Consolidation | Complete |
| DOC-02 | Phase 7 — Documentation & Validation Consolidation | Complete |
| DOC-03 | Phase 7 — Documentation & Validation Consolidation | Complete |
| INFRA-01 | Phase 7 — Documentation & Validation Consolidation | Complete |
| INFRA-02 | Phase 7 — Documentation & Validation Consolidation | Complete |

**Coverage:**
- v1 requirements: 18 total
- Mapped to phases: 18
- Unmapped: 0

---
*Requirements defined: 2026-03-20*
*Last updated: 2026-03-20 after roadmap creation*
