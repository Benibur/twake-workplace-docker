# Requirements: Twake Workplace Docker — Deployment Quality Audit

**Defined:** 2026-03-20
**Core Value:** A newcomer must be able to deploy the entire Twake Workplace stack by following the README alone

## v1 Requirements

Requirements for the audit. Phases map to README deployment steps. Infrastructure fixes emerge and are validated during each deployment step.

### Prerequisites

- [ ] **PREREQ-01**: README documents system requirements (Docker version, RAM 16GB+, disk space, vm.max_map_count)
- [ ] **PREREQ-02**: A working `.env.example` is provided with all required variables documented and sensible defaults
- [ ] **PREREQ-03**: An automated script or clear copy-paste block configures all `/etc/hosts` entries
- [ ] **PREREQ-04**: Docker registry access requirements are documented (how to login, or public alternatives)

### SSL & Certificates

- [ ] **SSL-01**: README documents when and how SSL certificates are generated (which script, which step)
- [ ] **SSL-02**: CA trust instructions (OS + browser) appear BEFORE any service startup steps

### Documentation

- [ ] **DOC-01**: README is rewritten as a self-sufficient deployment guide for first-time users
- [ ] **DOC-02**: A troubleshooting section covers common deployment failures and fixes
- [ ] **DOC-03**: Each deployment step includes a verification command to confirm success before proceeding

### Deployment Validation

- [ ] **DEPLOY-01**: Database layer (twake_db) starts successfully following only README instructions
- [ ] **DEPLOY-02**: Auth & proxy layer (twake_auth) starts successfully following only README instructions
- [ ] **DEPLOY-03**: Meet application starts and is accessible following only README instructions
- [ ] **DEPLOY-04**: LinShare application starts and is accessible following only README instructions
- [ ] **DEPLOY-05**: OnlyOffice application starts and is accessible following only README instructions
- [ ] **DEPLOY-06**: Calendar application starts and is accessible following only README instructions
- [ ] **DEPLOY-07**: TMail application starts and is accessible following only README instructions
- [ ] **DEPLOY-08**: Cozy Stack starts and is accessible following only README instructions
- [ ] **DEPLOY-09**: Chat application starts and is accessible following only README instructions
- [ ] **DEPLOY-10**: Full stack runs together without port conflicts or resource exhaustion

### Infrastructure Fixes (Discovered During Deployment)

- [ ] **INFRA-01**: All blockers discovered during deployment are fixed in scripts/config AND documented in README
- [ ] **INFRA-02**: Every fix is validated by re-executing the documented instructions (newbie rule)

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
| PREREQ-01 | Phase 1 | Pending |
| PREREQ-02 | Phase 1 | Pending |
| PREREQ-03 | Phase 1 | Pending |
| PREREQ-04 | Phase 1 | Pending |
| SSL-01 | Phase 2 | Pending |
| SSL-02 | Phase 2 | Pending |
| DOC-01 | All phases | Pending |
| DOC-02 | All phases | Pending |
| DOC-03 | All phases | Pending |
| DEPLOY-01 | Phase 3 | Pending |
| DEPLOY-02 | Phase 4 | Pending |
| DEPLOY-03 | Phase 5 | Pending |
| DEPLOY-04 | Phase 6 | Pending |
| DEPLOY-05 | Phase 7 | Pending |
| DEPLOY-06 | Phase 8 | Pending |
| DEPLOY-07 | Phase 9 | Pending |
| DEPLOY-08 | Phase 10 | Pending |
| DEPLOY-09 | Phase 11 | Pending |
| DEPLOY-10 | Phase 12 | Pending |
| INFRA-01 | All phases | Pending |
| INFRA-02 | All phases | Pending |

**Coverage:**
- v1 requirements: 18 total
- Mapped to phases: 18
- Unmapped: 0

---
*Requirements defined: 2026-03-20*
*Last updated: 2026-03-20 after initial definition*
