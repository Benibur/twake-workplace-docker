# Phase 7: Documentation & Validation Consolidation - Context

**Gathered:** 2026-03-23
**Status:** Ready for planning

<domain>
## Phase Boundary

Final phase: fix remaining README issues, add troubleshooting section, create audit report document, then full clean + redeploy from scratch to validate the README end-to-end. No new features or services — documentation and validation only.

</domain>

<decisions>
## Implementation Decisions

### /etc/hosts fix
- Reformat the block to ONE hostname per line (e.g., `127.0.0.1  auth.twake.local`)
- Add all missing user1-3 entries (user1-home, user1-drive, user1-settings, user1-mail, user1-chat, user1-notes, user1-dataproxy, etc.)
- Keep service group comments for readability
- This prevents line-break copy-paste failures that we experienced in Phase 4

### Troubleshooting section
- Claude adds a troubleshooting section covering at minimum:
  - Cert trust failures (browser shows ERR_CERT_AUTHORITY_INVALID)
  - Private registry access denied (LinShare pull fails)
  - Memory exhaustion (OpenSearch/Cassandra need 16GB+, vm.max_map_count)
  - OIDC callback failures (SSO session conflicts between apps → use incognito)
  - /etc/hosts misconfiguration (DNS_PROBE_FINISHED_NXDOMAIN)
  - Port conflicts (port 80/443 already in use)

### Bilan des fixes (audit report)
- Create a SEPARATE document (not in README) — e.g., AUDIT-REPORT.md
- Organized BY CATEGORY (not chronologically):
  - Bugs fixed (chat -it, MongoDB healthcheck quoting, LIVEKIT_API_URL localhost)
  - Config changes (wrapper.sh max_attempts, RabbitMQ start_period, Traefik configurable ports)
  - Infrastructure completeness (wrapper.sh linshare_app, OnlyOffice compose-wrapper.sh)
  - Documentation improvements (README rewrite, .env.example, /etc/hosts, SSL section)
  - Findings not resolved (script de déploiement automatisé, port conflict auto-detection)
- The chat `-it` → `-i` fix MUST be highlighted as a notable code modification

### Re-test from scratch
- AFTER all doc fixes are applied
- Full clean: docker compose down -v for each service group, remove all volumes
- Re-deploy following ONLY the README instructions
- Validate every step works as documented
- Note any new issues discovered during re-test

### Claude's Discretion
- Exact troubleshooting section content and ordering
- AUDIT-REPORT.md exact structure
- Whether to add a "services created on host — conflict risks" section (deferred from Phase 4)
- Verification commands at each README step (some may already be there from previous phases)

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Accumulated findings
- `.planning/phases/01-prerequisites/01-01-SUMMARY.md` — .env.example, README prereqs
- `.planning/phases/02-ssl-network-foundation/02-01-SUMMARY.md` — SSL section, network docs
- `.planning/phases/03-database-layer/03-01-SUMMARY.md` — MongoDB fix, RabbitMQ fix, Cassandra timeout
- `.planning/phases/04-auth-proxy-layer/04-01-SUMMARY.md` — Port 80 conflict, LDAP users, Traefik labels
- `.planning/phases/05-core-applications/05-01-SUMMARY.md` — OnlyOffice wrapper, README rewrite
- `.planning/phases/05-core-applications/05-02-SUMMARY.md` — Meet LIVEKIT fix, Calendar CA trust, SSO session conflict
- `.planning/phases/06-remaining-applications/06-01-SUMMARY.md` — wrapper.sh linshare_app, chat -it fix, TMail
- `.planning/phases/06-remaining-applications/06-02-SUMMARY.md` — Cozy + Chat deployed

### Current README
- `README.md` — Full file, needs /etc/hosts fix + troubleshooting section

### Project context
- `.planning/PROJECT.md` — Core value, constraints, newbie rule
- `.planning/REQUIREMENTS.md` — DOC-01, DOC-02, DOC-03, INFRA-01, INFRA-02

</canonical_refs>

<code_context>
## Existing Code Insights

### Files modified during Phases 1-6
- `README.md` — Heavily rewritten (prereqs, SSL, Steps 1-9)
- `.env` / `.env.example` — 3+2 variables (BASE_DOMAIN, LDAP_BASE_DN, MAIL_DOMAIN, TRAEFIK ports)
- `wrapper.sh` — max_attempts 40→80, linshare_app added
- `twake_db/docker-compose.yml` — MongoDB healthcheck fix, RabbitMQ start_period
- `twake_auth/docker-compose.yml` — Traefik ports configurable via .env
- `meet_app/docker-compose.yml` — LIVEKIT_API_URL localhost→livekit
- `chat_app/compose-wrapper.sh` — -it → -i fix
- `onlyoffice_app/compose-wrapper.sh` — NEW file (created for consistency)

### What still needs fixing
- README /etc/hosts block: one hostname per line + user1-3 entries
- README: add troubleshooting section
- NEW: AUDIT-REPORT.md document

</code_context>

<specifics>
## Specific Ideas

- The re-test from scratch is the ultimate validation of the newbie rule
- The AUDIT-REPORT.md is the deliverable that summarizes what was found and fixed
- Every README step should have a verification command (check completeness)

</specifics>

<deferred>
## Deferred Ideas

- Interactive deployment script (deploy.sh) — future milestone
- Automated port conflict detection (DX-02) — future milestone
- Prerequisite check script (check-prereqs.sh, DX-01) — future milestone
- Section "services on host — conflict risks" — could be added in this phase or deferred

</deferred>

---

*Phase: 07-documentation-validation-consolidation*
*Context gathered: 2026-03-23*
