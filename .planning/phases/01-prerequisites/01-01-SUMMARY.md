---
phase: 01-prerequisites
plan: 01
subsystem: docs
tags: [docker, readme, prerequisites, env, hosts, registry, sudo, opensearch]

# Dependency graph
requires: []
provides:
  - .env.example with 3 documented variables (BASE_DOMAIN, LDAP_BASE_DN, MAIL_DOMAIN)
  - README.md prerequisites section covering system requirements, kernel config, sudo, env setup, /etc/hosts, registry access
  - Grouped /etc/hosts block with ~40 hostnames labeled by service
  - Registry login + skip-LinShare path for external users
affects:
  - 02-network-setup
  - 03-databases
  - all phases (newcomer entry point)

# Tech tracking
tech-stack:
  added: []
  patterns:
    - "Documentation-only phase: no scripts modified, all fixes are README/env file changes"
    - ".env.example mirrors .env exactly — 3 variables only, service credentials stay in compose files"
    - "/etc/hosts block grouped by service with comment labels for per-service debugging"

key-files:
  created:
    - .env.example
  modified:
    - README.md

key-decisions:
  - "3-variable .env.example only — service credentials are hardcoded in individual compose files (POC design)"
  - "/etc/hosts kept as manual copy-paste block (no script) — automation deferred to v2 DX-01"
  - "Registry skip path given equal visual weight to login path — external users must be able to proceed without Linagora credentials"
  - "vm.max_map_count documented in prerequisites (not deployment) — set early to avoid silent TMail failure"
  - "sudo documented as requirement (not removed from wrapper.sh) — documentation-only phase"

patterns-established:
  - "Pattern 1: Phase 1 establishes newcomer-readable baseline; automation replaces manual steps in later phases"
  - "Pattern 2: Two-option registry section (Option A / Option B) for gated/public access choices"

requirements-completed:
  - PREREQ-01
  - PREREQ-02
  - PREREQ-03
  - PREREQ-04

# Metrics
duration: 2min
completed: 2026-03-20
---

# Phase 1 Plan 01: Prerequisites Summary

**Complete newcomer prerequisites guide: .env.example with 3-variable config, and README rewritten with system requirements table, vm.max_map_count kernel setup, sudo documentation, grouped /etc/hosts block, and registry skip path**

## Performance

- **Duration:** 2 min
- **Started:** 2026-03-20T13:43:36Z
- **Completed:** 2026-03-20T13:45:48Z
- **Tasks:** 2
- **Files modified:** 2

## Accomplishments

- Created `.env.example` with exactly 3 variables matching `.env` defaults, with inline comments explaining each variable and the POC credential design
- Replaced the 4-line stub Prerequisites/Configuration section in README.md with a comprehensive 7-subsection guide covering system requirements, kernel config, sudo, env setup, /etc/hosts (grouped by service), and registry access
- Reformatted the existing 6-line /etc/hosts block into 10 labeled service groups, preserving all ~40 hostnames while making the block scannable
- Added explicit skip path for LinShare with equal visual weight to the login path, unblocking external users without Linagora credentials

## Task Commits

Each task was committed atomically:

1. **Task 1: Create .env.example with documented variables** - `a7907bc` (feat)
2. **Task 2: Rewrite README prerequisites and configuration sections** - `bd3b2cd` (feat)

**Plan metadata:** (docs commit follows)

## Files Created/Modified

- `.env.example` - 3-variable environment template with inline documentation explaining BASE_DOMAIN, LDAP_BASE_DN, MAIL_DOMAIN and the POC credential design
- `README.md` - Prerequisites section rewritten from 15 lines to a 7-subsection guide; Architecture Overview and Deployment Instructions unchanged

## Decisions Made

- **3-variable .env.example only:** Service credentials (PostgreSQL, MongoDB, etc.) are hardcoded in individual compose files and are not in the root `.env`. The `.env.example` exactly mirrors `.env` — no more, no less.
- **Manual /etc/hosts block, no script:** Per the locked decision in CONTEXT.md, the copy-paste block approach was kept. Automation deferred to v2 (DX-01).
- **vm.max_map_count in prerequisites, not deployment:** Set early to prevent silent OpenSearch/TMail failure 8 service groups into deployment.
- **sudo documented, not removed:** Phase 1 is documentation-only. wrapper.sh sudo usage is documented as a requirement.

## Deviations from Plan

None - plan executed exactly as written.

## Issues Encountered

None.

## User Setup Required

None - no external service configuration required. Users follow the README prerequisites section before running any Docker command.

## Next Phase Readiness

- Prerequisites documentation complete. A newcomer can now verify their environment (Docker, RAM, disk, kernel settings, sudo, /etc/hosts, registry) before touching Docker.
- Phase 02 (network setup) can proceed — newcomers have the context needed to understand what `docker network create` does and why it's needed.
- The LinShare registry blocker documented in STATE.md is now addressed: the skip path is documented in README.

---
*Phase: 01-prerequisites*
*Completed: 2026-03-20*
