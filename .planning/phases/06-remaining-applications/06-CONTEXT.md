# Phase 6: Remaining Applications - Context

**Gathered:** 2026-03-23
**Status:** Ready for planning

<domain>
## Phase Boundary

Start TMail, Cozy Stack, and Chat following only README instructions. Fix known bugs (chat_app -it). Verify each app is accessible. Validate the full stack runs together without crash loops. Fix wrapper.sh to include linshare_app in START_ORDER.

</domain>

<decisions>
## Implementation Decisions

### Chat -it bug fix
- Replace `docker exec -it` with `docker exec -i` at line 52 of `chat_app/compose-wrapper.sh`
- This fix MUST be highlighted in the project bilan (Phase 7) as a notable code modification
- Chat builds 2 images (tom, fed) on first run — document expected build time (5-15 min) in README

### Cozy iframes
- CA trust was done in Phase 2 (browser-only, Chrome + Firefox)
- Claude evaluates which iframes are testable based on running services
- Iframes for services not deployed (LinShare) will be blank — expected behavior, document it

### Resource considerations
- TMail uses Cassandra (already in twake_db) + OpenSearch — heavy on RAM
- Not discussed in detail — Claude handles resource monitoring during deployment
- If OpenSearch fails, document vm.max_map_count requirement (already in Phase 1 prerequisites)

### wrapper.sh completeness
- Not discussed — but success criteria #4 requires fixing linshare_app in START_ORDER
- Claude handles this during execution

### Claude's Discretion
- Whether to fix wrapper.sh START_ORDER (add linshare_app) even though LinShare is skipped
- Which Cozy iframes to test (depends on which services are running)
- How to handle tmail_app if OpenSearch is too heavy for the machine
- README step formatting for Steps 7-9

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Application compose files
- `tmail_app/docker-compose.yml` — 4 services, uses Cassandra from twake_db
- `tmail_app/compose-wrapper.sh` — envsubst for multiple config files
- `cozy_stack/docker-compose.yml` — 2 services (cozy-stack + couchdb already in twake_db)
- `cozy_stack/compose-wrapper.sh` — envsubst for cozy.yaml
- `chat_app/docker-compose.yaml` — 7 services including 2 builds (tom, fed), Synapse
- `chat_app/compose-wrapper.sh` — Line 52: `docker exec -it` BUG to fix → `docker exec -i`

### Orchestration
- `wrapper.sh` — START_ORDER missing linshare_app. Success criteria requires fixing this.

### Current README
- `README.md` — Steps 7-9 (TMail, Cozy, Chat) still use old `cd && compose-wrapper.sh` pattern

### Prior findings
- `.planning/research/PITFALLS.md` — chat_app -it bug, vm.max_map_count for OpenSearch, 16GB+ RAM
- `.planning/phases/04-auth-proxy-layer/04-CONTEXT.md` — Port conflict pattern (configurable via .env)

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- `wrapper.sh up -d <app>` — same pattern as all previous phases
- compose-wrapper.sh pattern — envsubst + docker compose
- Cassandra already running in twake_db (no new Cassandra needed for tmail)

### Established Patterns
- Fix-then-retry with clean restart
- README: command + verification URL + wait time
- Never stop existing containers
- Port conflicts: configurable via .env

### Integration Points
- TMail depends on Cassandra (twake_db) + OpenSearch (in tmail_app compose)
- Cozy Stack depends on CouchDB (twake_db) + all other apps for iframes
- Chat depends on PostgreSQL (twake_db) + LDAP + Synapse + builds
- wrapper.sh START_ORDER: cozy_stack before chat_app and tmail_app

</code_context>

<specifics>
## Specific Ideas

- The -it → -i fix in chat_app MUST be called out in the project bilan as a notable modification
- First chat_app run will be slow (building tom and fed images)
- Cozy iframes for skipped services (LinShare) will show blank — document as expected

</specifics>

<deferred>
## Deferred Ideas

None — discussion stayed within phase scope

</deferred>

---

*Phase: 06-remaining-applications*
*Context gathered: 2026-03-23*
