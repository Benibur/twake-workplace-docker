# Phase 7: Documentation & Validation Consolidation - Research

**Researched:** 2026-03-23
**Domain:** Documentation quality, README auditing, clean-redeployment validation
**Confidence:** HIGH — all findings drawn directly from phase summaries and the current README; no external library research required

---

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions

- **/etc/hosts fix:** Reformat block to ONE hostname per line (e.g., `127.0.0.1  auth.twake.local`). Add all missing user1-3 entries (user1-home, user1-drive, user1-settings, user1-mail, user1-chat, user1-notes, user1-dataproxy, etc.). Keep service group comments for readability.
- **Troubleshooting section:** Claude adds a troubleshooting section covering at minimum: cert trust failures, private registry access denied, memory exhaustion, OIDC callback failures, /etc/hosts misconfiguration, port conflicts.
- **Bilan des fixes:** Create a SEPARATE document (AUDIT-REPORT.md), organized BY CATEGORY: bugs fixed, config changes, infrastructure completeness, documentation improvements, findings not resolved.
- **Chat `-it` fix must be highlighted** as a notable code modification in the audit report.
- **Re-test from scratch:** AFTER all doc fixes — full clean (docker compose down -v for each service group, remove all volumes), re-deploy following ONLY the README instructions, validate every step, note any new issues.

### Claude's Discretion

- Exact troubleshooting section content and ordering
- AUDIT-REPORT.md exact structure
- Whether to add a "services created on host — conflict risks" section (deferred from Phase 4)
- Verification commands at each README step (some may already be there from previous phases)

### Deferred Ideas (OUT OF SCOPE)

- Interactive deployment script (deploy.sh) — future milestone
- Automated port conflict detection (DX-02) — future milestone
- Prerequisite check script (check-prereqs.sh, DX-01) — future milestone
- Section "services on host — conflict risks" — may be added this phase or deferred

</user_constraints>

---

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|-----------------|
| DOC-01 | README is rewritten as a self-sufficient deployment guide for first-time users | The README is largely complete from Phases 1-6. This phase closes remaining gaps: /etc/hosts one-hostname-per-line format, troubleshooting section, and verification command completeness audit |
| DOC-02 | A troubleshooting section covers common deployment failures and fixes | All 6 mandated troubleshooting topics are drawn from real failures encountered during Phases 2-6; content is fully known |
| DOC-03 | Each deployment step includes a verification command to confirm success before proceeding | README Steps 1-9 already include verification commands; this phase audits completeness and adds any missing ones |
| INFRA-01 | All blockers discovered during deployment are fixed in scripts/config AND documented in README | All blockers were fixed in Phases 3-6; this phase validates that README documentation accurately reflects every fix |
| INFRA-02 | Every fix is validated by re-executing the documented instructions (newbie rule) | The clean redeploy is the final validation gate; follows only README instructions, no institutional knowledge |

</phase_requirements>

---

## Summary

Phase 7 is a pure documentation and validation phase. No new services, no new infrastructure. All 9 service groups are deployed and confirmed working at 34 containers. The remaining work is three categories: (1) close three known README gaps carried forward from earlier phases, (2) create AUDIT-REPORT.md documenting everything found and fixed across all phases, and (3) execute a full clean redeploy to validate the README end-to-end without any prior state.

The README is approximately 90% complete. Two concrete gaps remain: the /etc/hosts block uses multi-hostname lines that cause copy-paste failures (a real failure observed in Phase 4), and there is no troubleshooting section. DOC-03 (verification commands) appears mostly satisfied — each step already has a `docker compose ps` command and a verification URL — but a completeness audit is warranted. The "Verify Deployment" section (Step 3) references LinShare in the URL table without any annotation about the LinShare optional skip path.

The clean redeploy is the highest-risk task because it surfaces documentation gaps that only appear on a first run. The operator must follow only the README; any step that requires prior knowledge is a DOC-01 failure. Known areas to watch during the redeploy: cert trust must be done before HTTPS steps (already documented), the /etc/hosts block must be correct before any hostname resolution, wrapper.sh sudo behavior, and the Chat first-run 5-15 minute build time.

**Primary recommendation:** Complete the three README fixes first, then create AUDIT-REPORT.md, then execute the clean redeploy as the final gate.

---

## Standard Stack

This phase has no new library dependencies. All tooling is already installed.

### Tools in Use

| Tool | Purpose | Already Present |
|------|---------|-----------------|
| Docker Compose | All service group deployments | Yes |
| `./wrapper.sh` | Canonical deployment command for all service groups | Yes |
| `openssl verify` | Certificate chain verification | Yes |
| `docker compose ps` | Container health verification | Yes |
| `curl -sk` | URL reachability verification | Yes |
| `docker ps --filter status=restarting` | Crash loop detection | Yes |

**No new packages to install.**

---

## Architecture Patterns

### Current README Structure

The README has this structure after Phases 1-6:

```
README.md
├── Architecture Overview          (service descriptions — unchanged)
├── Prerequisites                  (system reqs, kernel, sudo, .env, /etc/hosts, registry)
├── SSL Certificates & CA Trust    (cert options, Chrome/Firefox trust steps, openssl verify)
├── Deployment Instructions
│   ├── 1. Create the Network     (docker network create + error explanation)
│   ├── 2. Start Services
│   │   ├── Step 1: twake_db      (with verification + wait time)
│   │   ├── Step 2: twake_auth    (with port conflict docs, verification URLs, login test)
│   │   ├── Step 3: onlyoffice_app
│   │   ├── Step 4: meet_app
│   │   ├── Step 5: linshare_app  (Optional)
│   │   ├── Step 6: calendar_app
│   │   ├── Step 7: tmail_app
│   │   ├── Step 8: cozy_stack
│   │   └── Step 9: chat_app
│   └── 3. Verify Deployment      (crash loop check + URL table)
└── Quick Start Guide             (credential table for user1/user2/user3)
```

**Missing:** Troubleshooting section (to be added after "Verify Deployment" or before "Quick Start Guide").

### Pattern: One Task Per Wave

This phase has two distinct workstreams that must be sequenced:

1. **Wave 1:** README fixes + AUDIT-REPORT.md creation (output: corrected documentation)
2. **Wave 2:** Clean redeploy validation (input: the corrected documentation, no prior state)

Wave 2 depends on Wave 1 being complete. The redeploy is a validation gate, not an implementation task.

### Anti-Patterns to Avoid

- **Anti-pattern: Fix README during the redeploy.** If a gap is found during the redeploy, log it, complete the redeploy, then fix in a separate commit. Do not interleave fixes with the validation run.
- **Anti-pattern: Use institutional knowledge during the redeploy.** The test is whether a newcomer can succeed. Do not apply any knowledge not in the README.
- **Anti-pattern: Skip verification between steps.** Each step's verification command must be run and pass before proceeding to the next.

---

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Deployment orchestration | Custom deploy script | `./wrapper.sh` | Already exists and is validated |
| Health checking | Custom polling loop | `docker compose ps` with expected states | Already documented in README |
| Container teardown | Manual `docker rm` loop | `docker compose down -v` per service group | Standard docker compose pattern |

---

## Concrete README Gaps Identified

### Gap 1: /etc/hosts — Multi-Hostname Lines (HIGH PRIORITY)

**Current state (lines 145-171):**
```
# Auth, SSO, and reverse proxy
127.0.0.1  auth.twake.local oauthcallback.twake.local manager.twake.local traefik.twake.local

# Calendar
127.0.0.1  calendar.twake.local excal.twake.local calendar-ng.twake.local tcalendar-side-service.twake.local sabre-dav.twake.local
```

**Problem observed in Phase 4:** Multi-hostname lines break when copy-pasted from rendered Markdown — line breaks are introduced, leaving partial entries. The user experienced DNS_PROBE_FINISHED_NXDOMAIN on hostnames that appeared to be in the block but were split onto a new line.

**Required fix:** Each hostname on its own line. Group comments preserved.

```
# Auth, SSO, and reverse proxy
127.0.0.1  auth.twake.local
127.0.0.1  oauthcallback.twake.local
127.0.0.1  manager.twake.local
127.0.0.1  traefik.twake.local
```

This also forces explicit enumeration of every hostname, making it impossible to silently omit an entry.

**User entries already present in current README (lines 169-171):** user1.twake.local, user1-home.twake.local, user1-linshare.twake.local, user1-drive.twake.local, user1-settings.twake.local, user1-mail.twake.local, user1-chat.twake.local, user1-notes.twake.local, user1-dataproxy.twake.local (and same for user2, user3). These entries ARE present in the current README but are on multi-hostname lines. The fix is formatting-only — expand to one per line.

**Confidence:** HIGH — gap directly observed and documented in Phase 4 Summary (04-01-SUMMARY.md deviations section).

### Gap 2: No Troubleshooting Section

**Current state:** README ends at the Quick Start Guide credential table (line 576). No troubleshooting section exists.

**Required content (from CONTEXT.md locked decisions):**

| Topic | Root Cause | Fix |
|-------|-----------|-----|
| `NET::ERR_CERT_AUTHORITY_INVALID` | CA not trusted in browser | Import root-ca.pem (SSL section) |
| LinShare pull fails (access denied) | Not logged into Linagora registry | `docker login docker-registry.linagora.com:5000` or skip LinShare |
| OpenSearch/Cassandra OOM or crash | vm.max_map_count not set, or insufficient RAM | `sysctl -w vm.max_map_count=262144`, verify 16GB+ free |
| OIDC callback redirects to wrong app | SSO session cookie conflict from prior OIDC flow | Use incognito/private window for testing multiple apps |
| DNS_PROBE_FINISHED_NXDOMAIN | /etc/hosts entry missing or copy-paste truncated | Re-check /etc/hosts block, ensure all lines present |
| Port 80/443 already in use | Another service (nginx, apache, Caddy) on the host | `sudo ss -tlnp sport = :80` then Option A or B from Step 2 |

**Confidence:** HIGH — all 6 items are drawn from real failures documented in Phase summaries.

### Gap 3: DOC-03 Verification Command Completeness

**Assessment of current README steps:**

| Step | Verification Command | Verification URL | Status |
|------|---------------------|-----------------|--------|
| Step 1 (twake_db) | `sudo docker compose -f twake_db/docker-compose.yml ps` | — | PRESENT |
| Step 2 (twake_auth) | `sudo docker compose -f twake_auth/docker-compose.yml ps` | auth, manager, traefik URLs | PRESENT |
| Step 3 (onlyoffice_app) | `docker compose -f onlyoffice_app/docker-compose.yml ps` | https://onlyoffice.twake.local | PRESENT |
| Step 4 (meet_app) | `docker compose -f meet_app/docker-compose.yml ps` | https://meet.twake.local | PRESENT |
| Step 5 (linshare_app) | — | https://linshare.twake.local | MISSING explicit `ps` verification |
| Step 6 (calendar_app) | `docker compose -f calendar_app/docker-compose.yml ps` | https://calendar.twake.local | PRESENT |
| Step 7 (tmail_app) | `docker compose -f tmail_app/docker-compose.yml ps` | https://mail.twake.local | PRESENT |
| Step 8 (cozy_stack) | `docker compose -f cozy_stack/docker-compose.yml ps` | https://user1.twake.local | PRESENT |
| Step 9 (chat_app) | `docker compose -f chat_app/docker-compose.yaml ps` | https://chat.twake.local/web/ | PRESENT |

**Step 5 (LinShare)** currently reads: "If you have registry access and are logged in: `./wrapper.sh up -d linshare_app`. Verify: Open https://linshare.twake.local in your browser." It lacks a `docker compose ps` verification command. Since it's optional, the fix is minimal — add the `ps` command with expected output before the URL.

**"Verify Deployment" URL table** (after Step 9) includes `https://matrix.twake.local/_matrix/static/` but the table has no annotation noting that LinShare is absent if it was skipped. This is a minor gap — the user might be confused if linshare.twake.local returns 502.

---

## Complete Fix Inventory for AUDIT-REPORT.md

This is the authoritative list of all fixes applied across Phases 1-6. AUDIT-REPORT.md must organize these by category.

### Category: Bugs Fixed

| Bug | File | Phase | Fix | Commit |
|-----|------|-------|-----|--------|
| MongoDB healthcheck `quit()` treated as string literal (outer single-quote quoting in exec-form YAML) | twake_db/docker-compose.yml | 03 | Removed outer single quotes from `--eval` argument | 9314fc2 |
| LIVEKIT_API_URL pointed to localhost (container self-reference, not livekit service) | meet_app/docker-compose.yml | 05-02 | Changed `http://localhost:7880` to `http://livekit:7880` | 35c3a3c |
| `chat_app/compose-wrapper.sh` used `docker exec -it` — TTY not available in non-interactive shells | chat_app/compose-wrapper.sh | 06-01 | Removed `-t` flag → `docker exec -i` | 07ce449 |
| `users.ldif` contained template placeholders instead of actual LDAP base DNs — blocked SSO login | twake_db/ldap/bootstrap/users.ldif | 04 | Substituted correct LDAP base DNs | f18e28a |

### Category: Configuration Changes

| Change | File | Phase | Reason | Commit |
|--------|------|-------|--------|--------|
| `wrapper.sh` max_attempts doubled from 40 to 80 (240s ceiling) | wrapper.sh | 03 | Cassandra start_period is 120s; original 40 attempts timed out before health-checking began | 9314fc2 |
| RabbitMQ `start_period: 15s` added to healthcheck | twake_db/docker-compose.yml | 03 | Entrypoint does a stop+restart during init; without start_period, 3 retries exhaust in 9s before RabbitMQ is ready | 9314fc2 |
| Traefik ports made configurable via `.env` (`TRAEFIK_HTTP_PORT`, `TRAEFIK_HTTPS_PORT`) | twake_auth/docker-compose.yml | 04 | Port 80/443 conflict resolution (Option B) requires changing host-side ports without editing compose file directly | f18e28a |

### Category: Infrastructure Completeness

| Addition | File | Phase | Reason | Commit |
|----------|------|-------|--------|--------|
| `onlyoffice_app/compose-wrapper.sh` created (NEW FILE) | onlyoffice_app/compose-wrapper.sh | 05-01 | OnlyOffice had no wrapper; inconsistent with all other service groups which use compose-wrapper.sh + wrapper.sh delegation | c0f3f40 |
| `linshare_app` added to `wrapper.sh` REPOS, START_ORDER, and STOP_ORDER | wrapper.sh | 06-01 | linshare_app was silently omitted from all three arrays — `./wrapper.sh up -d linshare_app` would silently fail | 07ce449 |

### Category: Documentation Improvements

| Improvement | File | Phase | What Changed |
|------------|------|-------|-------------|
| Prerequisites section rewritten (system requirements table, kernel config, sudo, .env, /etc/hosts, registry) | README.md | 01 | Was 4-line stub; now 7-subsection guide |
| `.env.example` created with 3-variable config and inline comments | .env.example | 01 | Did not exist |
| SSL Certificates & CA Trust section added before any `docker compose up` | README.md | 02 | Was in Quick Start (post-deploy); moved to pre-deploy with Chrome/Firefox import steps |
| Docker network "already exists" error documented as expected | README.md | 02 | Users would see what looks like a failure on re-run |
| README Steps 1-9 fully rewritten to `./wrapper.sh up -d <app>` pattern with wait times, verification commands, verification URLs | README.md | 03-06 | Original README had wrong commands, no wait times, no verification |
| Port conflict documentation added to Step 2 (Options A and B) | README.md | 04 | Port 80 conflict was a blocking failure; now documented with two resolution paths |
| CA trust reminder added to Step 2 | README.md | 04 | Browser verification cannot proceed without it; easy to forget |
| Login redirect to user1-home.twake.local documented as expected at Step 2 | README.md | 04 | Without this note, the redirect looks like a failure (Cozy Stack not yet started) |
| LinShare step marked Optional with explicit skip path | README.md | 05-01 | External users without Linagora credentials were blocked |
| patcher-cozy Exited(0) documented as expected terminal state | README.md | 06-02 | Looks like a failure; is correct behavior |
| Chat first-run 5-15 minute build time documented | README.md | 06-02 | Unexpected 15-minute wait would look like a hang |

### Category: Findings Not Resolved (Deferred)

| Finding | Status | Future Path |
|---------|--------|------------|
| Interactive deployment script (deploy.sh) | Deferred to v2 | DX future milestone |
| Automated port conflict detection | Deferred to v2 | DX-02 future milestone |
| Prerequisite check script (check-prereqs.sh) | Deferred to v2 | DX-01 future milestone |
| SSO session conflict (OIDC cookie) when testing multiple apps in same browser session | Documented in troubleshooting (Phase 7); no config fix possible | Known multi-app OIDC behavior |

---

## Clean Redeploy Protocol

### Teardown Sequence

Volumes must be removed to simulate a true first run. Use `down -v` for each service group in reverse START_ORDER:

```bash
# Reverse START_ORDER (from wrapper.sh STOP_ORDER)
docker compose -f chat_app/docker-compose.yaml down -v
docker compose -f cozy_stack/docker-compose.yml down -v
docker compose -f tmail_app/docker-compose.yml down -v
docker compose -f calendar_app/docker-compose.yml down -v
docker compose -f linshare_app/docker-compose.yml down -v   # only if deployed
docker compose -f meet_app/docker-compose.yml down -v
docker compose -f onlyoffice_app/docker-compose.yml down -v
docker compose -f twake_auth/docker-compose.yml down -v
docker compose -f twake_db/docker-compose.yml down -v
docker network rm twake-network
```

Additionally, remove Docker images built from source (to test full first-run):
```bash
# Chat builds tom and fed from local Dockerfiles
docker rmi $(docker images --filter=reference='*tom*' -q) 2>/dev/null || true
docker rmi $(docker images --filter=reference='*fed*' -q) 2>/dev/null || true
```

### Validation Gate

At the end of the clean redeploy, all of the following must pass:

```bash
docker ps --filter status=restarting   # empty output (no crash loops)
docker ps --format "{{.Names}}" | wc -l  # 30+ containers
```

Plus each step's individual verification command and URL.

### Expected Timing for Clean Redeploy

| Step | Service Group | Expected Wait |
|------|--------------|--------------|
| Step 1 | twake_db | 3-5 min (Cassandra 2-min grace period) |
| Step 2 | twake_auth | 2-5 min (LemonLDAP 2-min grace period) |
| Step 3 | onlyoffice_app | 2-5 min |
| Step 4 | meet_app | 3-10 min first run (image builds) |
| Step 5 | linshare_app | Variable (registry pull) |
| Step 6 | calendar_app | 3-5 min (Java backend CA import) |
| Step 7 | tmail_app | 3-5 min (OpenSearch ~2 min) |
| Step 8 | cozy_stack | 1-2 min |
| Step 9 | chat_app | 5-15 min first run (tom and fed image builds) |
| **Total** | | **~30-60 min** |

---

## Common Pitfalls

### Pitfall 1: /etc/hosts Copy-Paste Line Truncation
**What goes wrong:** Multi-hostname lines in /etc/hosts get split by a newline when copy-pasted from rendered Markdown. The entry `127.0.0.1  auth.twake.local oauthcallback.twake.local` becomes two lines, with `oauthcallback.twake.local` on a line without an IP, which is silently ignored by the OS.
**Why it happens:** Markdown viewers may introduce line breaks at display width; terminal copy cuts at visible line boundaries.
**How to avoid:** One hostname per line. Observed and documented in Phase 4 verification.
**Warning signs:** `ping -c1 <hostname>` returns `Name or service not known` for a hostname you thought you added.

### Pitfall 2: CA Trust Not Done Before HTTPS Steps
**What goes wrong:** `NET::ERR_CERT_AUTHORITY_INVALID` blocks all browser verification.
**Why it happens:** Self-signed CA is not trusted by default. The original README had this after the deployment steps; the fix (Phase 2) moved it before.
**How to avoid:** README already has the CA trust section before any `docker compose up`. Verify during redeploy that the section ordering is clear.
**Warning signs:** Browser shows red certificate warning on first HTTPS URL.

### Pitfall 3: wrapper.sh sudo in Non-Interactive Shell
**What goes wrong:** `./wrapper.sh up -d <app>` prompts for sudo password in a terminal that cannot accept input, hanging or timing out.
**Why it happens:** wrapper.sh uses `sudo docker compose` throughout. The executor runs in non-interactive mode.
**How to avoid:** README documents that passwordless sudo is required OR user is in docker group. The redeploy executor should use direct `docker compose` without sudo if in docker group.
**Warning signs:** `sudo: a terminal is required to read the password`.

### Pitfall 4: Cassandra/OpenSearch OOM on Low-Memory Hosts
**What goes wrong:** Cassandra or OpenSearch container exits immediately with OOM or fails to start.
**Why it happens:** Cassandra requires ~3-4GB heap; OpenSearch requires vm.max_map_count=262144 and ~2GB.
**How to avoid:** Prerequisites section already documents 16GB RAM requirement and vm.max_map_count. Verify the sysctl setting before Step 7.
**Warning signs:** `docker logs opensearch --tail 30` shows `max virtual memory areas vm.max_map_count [65530] is too low`.

### Pitfall 5: SSO Session Cookie Conflict (Multi-App Testing)
**What goes wrong:** After logging into Meet, navigating to Calendar in the same browser tab causes the OIDC callback to redirect to `meet.twake.local` instead of `calendar.twake.local`.
**Why it happens:** LemonLDAP OIDC state cookie from the Meet session is still present; Calendar's OIDC flow picks up the wrong state.
**How to avoid:** Use a separate incognito/private window for each app's independent OIDC test.
**Warning signs:** After navigating to calendar.twake.local, the browser redirects to meet.twake.local.

---

## AUDIT-REPORT.md Structure Recommendation

Based on the CONTEXT.md locked decision (organized by category), the following structure is recommended:

```markdown
# Twake Workplace Docker — Deployment Audit Report

**Audit conducted:** 2026-03-20 to 2026-03-23
**Phases:** 1-7 (Prerequisites through Documentation & Validation Consolidation)
**Core value:** A newcomer must be able to deploy the entire stack by following the README alone

## Summary

[2-3 sentence summary: what was done, how many bugs fixed, final state]

## 1. Bugs Fixed

Notable code modifications that changed runtime behavior.

> **Notable fix — chat `-it` TTY bug:** `chat_app/compose-wrapper.sh` used `docker exec -it` which
> requires a TTY. This fails silently in non-interactive shell environments (CI, automation,
> non-terminal terminals). Changed to `docker exec -i`. This is a correctness fix — the `-t` flag
> should only be present when stdin is a terminal.

[Full bugs table]

## 2. Configuration Changes

Tuning changes to timing, ports, or environment variables.
[Config changes table]

## 3. Infrastructure Completeness

New files and missing registrations that were added.
[Infra completeness table]

## 4. Documentation Improvements

README sections added, rewritten, or reorganized.
[Documentation improvements table]

## 5. Findings Not Resolved

Known issues deferred to future work.
[Deferred items table with future path]

## Appendix: Requirement Coverage

[Final state of all REQUIREMENTS.md items]
```

---

## Validation Architecture

### Test Framework

| Property | Value |
|----------|-------|
| Framework | Manual validation (shell commands + browser verification) |
| Config file | None — no automated test suite exists |
| Quick run command | `docker compose -f <app>/docker-compose.yml ps` |
| Full suite command | See Clean Redeploy Protocol above |

### Phase Requirements → Test Map

| Req ID | Behavior | Test Type | Automated Command | File Exists? |
|--------|----------|-----------|-------------------|-------------|
| DOC-01 | README guides newcomer through full deployment | Manual redeploy | Run each README step sequentially, no prior knowledge | N/A |
| DOC-02 | Troubleshooting section covers 6 failure modes | Manual review | Visual inspection of troubleshooting section completeness | ❌ Wave 0 — section must be written |
| DOC-03 | Each step has a verification command | Manual review | Check each step for `docker compose ps` + URL | Partial — Step 5 missing |
| INFRA-01 | All blockers fixed AND documented | Manual review | Cross-reference AUDIT-REPORT.md against SUMMARY.md files | ❌ Wave 0 — AUDIT-REPORT.md must be written |
| INFRA-02 | Every fix validated by re-executing documented instructions | Clean redeploy | Full clean redeploy following README only | ❌ Wave 0 — must execute after doc fixes |

### Sampling Rate

- **Per task commit:** `docker compose -f <relevant_app>/docker-compose.yml ps`
- **Per wave merge:** Full clean redeploy (Wave 2 only)
- **Phase gate:** All 9 service groups accessible via HTTPS before `/gsd:verify-work`

### Wave 0 Gaps

- [ ] README troubleshooting section — covers DOC-02
- [ ] README /etc/hosts one-hostname-per-line fix — covers DOC-01 / Phase 4 deferred item
- [ ] README Step 5 (LinShare) `docker compose ps` verification command — covers DOC-03
- [ ] `AUDIT-REPORT.md` — covers INFRA-01
- [ ] Clean redeploy execution and sign-off — covers INFRA-02

---

## Sources

### Primary (HIGH confidence)
- `.planning/phases/01-prerequisites/01-01-SUMMARY.md` — Phase 1 accomplishments, decisions, commit hashes
- `.planning/phases/02-ssl-network-foundation/02-01-SUMMARY.md` — SSL section content, decisions
- `.planning/phases/03-database-layer/03-01-SUMMARY.md` — MongoDB fix, RabbitMQ fix, Cassandra timing, commits
- `.planning/phases/04-auth-proxy-layer/04-01-SUMMARY.md` — Port conflict docs, /etc/hosts deferred items, users.ldif fix
- `.planning/phases/05-core-applications/05-01-SUMMARY.md` — OnlyOffice wrapper, README Steps 3-6
- `.planning/phases/05-core-applications/05-02-SUMMARY.md` — LIVEKIT_API_URL fix, SSO session conflict, Calendar CA trust
- `.planning/phases/06-remaining-applications/06-01-SUMMARY.md` — chat -it fix, linshare_app wrapper.sh, TMail
- `.planning/phases/06-remaining-applications/06-02-SUMMARY.md` — Cozy + Chat, full stack 34 containers
- `README.md` — Current state, lines 136-576 reviewed for gap analysis
- `.planning/phases/07-documentation-validation-consolidation/07-CONTEXT.md` — Locked decisions, deferred items

### Secondary (MEDIUM confidence)
- `.planning/REQUIREMENTS.md` — Requirement IDs and descriptions
- `.planning/STATE.md` — Accumulated decisions and blockers

### Tertiary (LOW confidence)
- None — all findings are grounded in primary sources (code and phase summaries)

---

## Metadata

**Confidence breakdown:**
- README gap inventory: HIGH — gaps drawn directly from README content and phase summaries
- AUDIT-REPORT.md fix inventory: HIGH — all fixes drawn from SUMMARY.md files with commit hashes
- Troubleshooting content: HIGH — all 6 topics are real failures documented in phase summaries
- Clean redeploy protocol: HIGH — teardown sequence derived from wrapper.sh STOP_ORDER pattern
- Timing estimates: MEDIUM — based on Phase execution durations; first-run image pulls may vary

**Research date:** 2026-03-23
**Valid until:** N/A — this is a closed-loop documentation audit; findings are stable
