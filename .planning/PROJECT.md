# Twake Workplace Docker — Deployment Quality Audit

## What This Is

An audit and improvement project for the twake-workplace-docker repository. The goal is to deploy the full Docker Compose stack on a local PC from scratch — as a user who doesn't know the codebase — and systematically identify documentation gaps, configuration friction, and deployment blockers. Each issue discovered is fixed iteratively, resulting in improved docs and a more robust docker-compose setup.

## Core Value

A newcomer must be able to deploy the entire Twake Workplace stack by following the README alone, without prior knowledge of the codebase or its internals.

## Requirements

### Validated

- Provide a working `.env.example` or document all required environment variables — Validated in Phase 1: Prerequisites
- Automate `/etc/hosts` configuration (script or clear instructions) — Validated in Phase 1: Prerequisites (grouped copy-paste block)
- Clarify the SSL certificate setup (generation, location, trust) — Validated in Phase 2: SSL & Network Foundation

### Active

- [ ] Deploy the full stack end-to-end on a local machine
- [ ] Identify and document every blocker encountered during deployment
- [ ] Ensure no port conflicts with common local services
- [ ] Clarify the SSL certificate setup (generation, location, trust)
- [ ] Fix the root `docker-compose.yaml` to include all 9 services
- [ ] Document Docker registry access requirements (or provide public alternatives)
- [ ] Add health checks and startup order dependencies
- [ ] Clarify `wrapper.sh` vs `compose-wrapper.sh` usage
- [ ] Add system prerequisites (Docker versions, RAM/CPU, disk space)
- [ ] Add troubleshooting section for common failures
- [ ] Improve README to be self-sufficient for a first-time deployer

### Out of Scope

- Modifying application code (backend/frontend) — we only touch infra/config/docs
- Production deployment — this is for local/dev deployment only
- Adding new services — we audit and improve what exists
- CI/CD pipeline — out of scope for this audit

## Context

- The repository contains 9 interconnected services: databases (PostgreSQL, MongoDB, CouchDB, OpenLDAP, Valkey), authentication (Traefik, LemonLDAP), and applications (Meet, LinShare, OnlyOffice, Calendar, TMail, Cozy Stack, Chat)
- Each service has its own docker-compose.yml and wrapper scripts that generate configuration dynamically from a root `.env` file
- The stack uses `*.twake.local` domains with a self-signed CA certificate
- Some Docker images are in a private Linagora registry — this is a known blocker for external users
- The root `docker-compose.yaml` only includes 5 of 9 services (missing onlyoffice, calendar, tmail, chat)
- Codebase mapping available in `.planning/codebase/`

## Constraints

- **Approach**: Iterative — deploy step by step, fix issues as encountered, validate each fix immediately
- **Newbie Rule (CRITICAL)**: During deployment, execute ONLY actions that a newcomer would find in the README or in output from documented commands. No undocumented shortcuts, no "I know how to fix this" initiatives. When a blocker is found: (1) fix the tools/scripts/config first, (2) update the README, (3) then re-execute using only the documented instructions. This ensures every improvement is validated from the user's perspective.
- **Environment**: Local Linux PC (Ubuntu/Debian-based)
- **Scope**: Infrastructure, configuration, and documentation only — no application code changes
- **Registry**: Some images may require Linagora registry access — document workarounds if unavailable

## Key Decisions

| Decision | Rationale | Outcome |
|----------|-----------|---------|
| Iterative deploy-and-fix over batch-improve-then-test | Discover real blockers by hitting them; each fix validated immediately | -- Pending |
| Fix docs and docker-compose in the same branch | Changes are tightly coupled — a doc fix often requires a config fix | -- Pending |
| Phases map to README deployment steps | Number of phases determined by the actual README structure, not predetermined | -- Pending |
| Strict newbie simulation | Never take undocumented actions — fix docs/tools first, then follow them | -- Pending |

---
*Last updated: 2026-03-20 after Phase 2 completion*
