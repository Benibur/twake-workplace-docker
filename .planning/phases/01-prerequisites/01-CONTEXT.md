# Phase 1: Prerequisites - Context

**Gathered:** 2026-03-20
**Status:** Ready for planning

<domain>
## Phase Boundary

Document all prerequisites so a newcomer can confirm their environment is ready before running any Docker command. This includes system requirements, environment variables, /etc/hosts configuration, Docker registry access, and sudo requirements. No Docker containers are started in this phase.

</domain>

<decisions>
## Implementation Decisions

### .env strategy
- Current `.env` has only 3 variables (`BASE_DOMAIN`, `LDAP_BASE_DN`, `MAIL_DOMAIN`) — analysis confirmed these are the only user-facing variables. All others are script-internal.
- Create a `.env.example` with comments explaining each variable, when to modify it, and that `LDAP_BASE_DN` and `MAIL_DOMAIN` must stay consistent with `BASE_DOMAIN`.
- Leave the existing `.env` untouched (it's the working config).

### /etc/hosts configuration
- Keep as a copy-paste block in the README (no automation script).
- Reformat the current 4-line unreadable block into something clearer — grouped by service with comments.
- Add a verification command (e.g., `ping twake.local`) to confirm it worked.
- Claude has discretion on exact formatting (grouped by service vs one-per-line).

### Registry access
- Document the `docker login docker-registry.linagora.com:5000` command for users with Linagora credentials.
- Document a clear skip path for LinShare: "If you don't have access to the Linagora registry, skip LinShare — all other services work without it."
- Only LinShare uses the private registry (4 images). All other 8 service groups use public images.

### sudo requirement
- Document in the prerequisites section that `wrapper.sh` uses `sudo docker compose`.
- Users must either run with sudo or be in the `docker` group.
- Do NOT modify the scripts — just document the existing behavior.

### Claude's Discretion
- Exact formatting of `/etc/hosts` block (grouped by service is preferred)
- System requirements values (Docker version minimums, RAM, disk — to be determined from compose analysis)
- Whether to include a "quick check" command block at the end of prerequisites

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Project configuration
- `.env` — Current environment variables (3 vars: BASE_DOMAIN, LDAP_BASE_DN, MAIL_DOMAIN)
- `wrapper.sh` — Main orchestrator script; uses `sudo docker compose`, defines START_ORDER and health check logic

### Current documentation
- `README.md` — Current deployment guide; prerequisites section needs rewriting

### Research findings
- `.planning/research/FEATURES.md` — Table stakes features for newcomer-friendly Docker projects
- `.planning/research/PITFALLS.md` — Common deployment blockers (registry, sudo, /etc/hosts)
- `.planning/research/ARCHITECTURE.md` — Service dependency chain and startup order

### Codebase analysis
- `.planning/codebase/STACK.md` — Technology stack details
- `.planning/codebase/CONCERNS.md` — Known issues and technical debt

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- `.env` already has the 3 essential variables with correct defaults — `.env.example` can mirror this with added comments
- `wrapper.sh` lines 8-23 contain the complete REPOS and START_ORDER definitions — these reveal all 8 managed services (linshare_app is missing)
- README.md lines 78-86 have the current /etc/hosts block — needs reformatting, not replacement

### Established Patterns
- `envsubst` pattern: every compose-wrapper.sh uses `envsubst '$BASE_DOMAIN ...'` to generate config from templates — only `BASE_DOMAIN`, `LDAP_BASE_DN`, and `MAIL_DOMAIN` are injected from the root `.env`
- `sudo docker compose --env-file ../.env` pattern: used consistently across wrapper.sh and compose-wrappers

### Integration Points
- README.md is the primary file to modify for this phase
- `.env.example` is a new file to create alongside `.env`
- No script modifications needed in this phase — documentation only

</code_context>

<specifics>
## Specific Ideas

- The `.env.example` should be short and clear — not an overwhelming config file
- /etc/hosts block should help the user understand which entries serve which service
- Registry skip path must be prominent, not buried in a footnote

</specifics>

<deferred>
## Deferred Ideas

- Interactive deployment script (deploy.sh) that guides the user through service selection, port checks, /etc/hosts generation, and orchestrated startup — capture as a future milestone after README improvements are complete
- Port conflict detection script — v2 requirement (DX-02)
- Prerequisite check script (check-prereqs.sh) — v2 requirement (DX-01)

</deferred>

---

*Phase: 01-prerequisites*
*Context gathered: 2026-03-20*
