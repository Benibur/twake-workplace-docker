# Phase 5: Core Applications - Context

**Gathered:** 2026-03-22
**Status:** Ready for planning

<domain>
## Phase Boundary

Start Meet, OnlyOffice, and Calendar (skip LinShare — private registry). Verify each app's UI is reachable. Fix any blockers by updating scripts/config AND README before re-executing. Align README deployment order with wrapper.sh START_ORDER.

</domain>

<decisions>
## Implementation Decisions

### LinShare skip path
- Skip LinShare entirely — no access to Linagora private registry
- Document the skip clearly in README with explanation that LinShare requires registry credentials
- The other 3 apps work independently of LinShare
- DEPLOY-04 (LinShare) is satisfied by documenting the skip path

### Deployment order
- Follow wrapper.sh START_ORDER: onlyoffice → meet → calendar
- Align the README steps to match this order (currently README has a different order)
- LinShare step becomes a "skip or deploy" note between the other steps

### OnlyOffice consistency
- Create a `compose-wrapper.sh` for onlyoffice_app to match the pattern of all other services
- This makes the deployment consistent: every service uses `./compose-wrapper.sh up -d`
- The wrapper can be minimal (just pass-through to docker compose with env-file)

### Per-app verification
- Page d'accueil suffit — verify HTTP 200 and page displays in browser
- Expected URLs:
  - `https://meet.twake.local` — Meet video conferencing UI
  - `https://onlyoffice.twake.local` — OnlyOffice document editor
  - `https://calendar.twake.local` — Calendar app
- No functional testing (create meeting, upload file, etc.) at this stage

### Claude's Discretion
- Exact compose-wrapper.sh content for OnlyOffice
- Whether meet_app port 7880 needs port conflict check in README
- Exact README step numbering after reordering
- Whether to add health checks to services that lack them

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Application compose files
- `meet_app/docker-compose.yml` — 2 services, port 7880 exposed, public images
- `meet_app/compose-wrapper.sh` — envsubst for nginx.conf
- `onlyoffice_app/docker-compose.yml` — 2 services, NO compose-wrapper.sh (to be created)
- `calendar_app/docker-compose.yml` — 7 services, compose-wrapper.sh with multiple envsubst calls
- `calendar_app/compose-wrapper.sh` — Complex: envsubst for 5 config files + Java CA trust import
- `linshare_app/docker-compose.yml` — 6 services, 4 private registry images (SKIP)

### Orchestration
- `wrapper.sh` — START_ORDER: twake_db, twake_auth, cozy_stack, onlyoffice_app, meet_app, calendar_app, chat_app, tmail_app. linshare_app is MISSING.

### Current README
- `README.md` — Steps 3-5 currently list Meet → LinShare → OnlyOffice (wrong order, no Calendar step)

### Prior context
- `.planning/phases/04-auth-proxy-layer/04-CONTEXT.md` — Port conflict handling pattern, fix-then-retry
- `.planning/phases/03-database-layer/03-CONTEXT.md` — Clean restart, minimal README updates

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- `wrapper.sh up -d <app>` — starts individual app with health waiting
- compose-wrapper.sh pattern — source .env, envsubst templates, docker compose up
- All apps use Traefik labels for routing — same pattern as twake_auth

### Established Patterns
- Fix-then-retry with clean restart
- README: command + verification URL + wait time
- Never stop existing containers — resolve conflicts by remapping ports

### Integration Points
- All apps depend on twake_auth (Traefik routing) and twake_db (databases)
- meet_app exposes port 7880 on host (LiveKit) — potential conflict
- calendar_app has Java CA trust import in its wrapper — may need the self-signed CA
- onlyoffice_app needs a compose-wrapper.sh created for consistency

</code_context>

<specifics>
## Specific Ideas

- This is 3 apps (not 4) since LinShare is skipped
- Each app should be deployed independently and verified before moving to the next
- The README order must match wrapper.sh START_ORDER for consistency

</specifics>

<deferred>
## Deferred Ideas

- LinShare deployment with registry access — requires Linagora credentials, deferred indefinitely
- Functional testing of apps (create meeting, edit document, etc.) — out of scope for deployment audit
- Adding linshare_app to wrapper.sh START_ORDER — Phase 6 or Phase 7

</deferred>

---

*Phase: 05-core-applications*
*Context gathered: 2026-03-22*
