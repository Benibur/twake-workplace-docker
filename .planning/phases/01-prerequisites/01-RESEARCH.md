# Phase 1: Prerequisites - Research

**Researched:** 2026-03-20
**Domain:** Docker Compose multi-service deployment onboarding — documentation and environment setup
**Confidence:** HIGH

---

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions

- **.env strategy:** Current `.env` has only 3 variables (`BASE_DOMAIN`, `LDAP_BASE_DN`, `MAIL_DOMAIN`) — confirmed only user-facing variables. Create `.env.example` with comments explaining each variable, when to modify it, and that `LDAP_BASE_DN` and `MAIL_DOMAIN` must stay consistent with `BASE_DOMAIN`. Leave existing `.env` untouched.
- **/etc/hosts configuration:** Keep as a copy-paste block in the README (no automation script). Reformat the current 4-line unreadable block into something clearer — grouped by service with comments. Add a verification command (e.g., `ping twake.local`) to confirm it worked.
- **Registry access:** Document the `docker login docker-registry.linagora.com:5000` command for users with Linagora credentials. Document a clear skip path for LinShare: "If you don't have access to the Linagora registry, skip LinShare — all other services work without it." Only LinShare uses the private registry (4 images). All other 8 service groups use public images.
- **sudo requirement:** Document in the prerequisites section that `wrapper.sh` uses `sudo docker compose`. Users must either run with sudo or be in the `docker` group. Do NOT modify the scripts — just document the existing behavior.

### Claude's Discretion

- Exact formatting of `/etc/hosts` block (grouped by service is preferred)
- System requirements values (Docker version minimums, RAM, disk — to be determined from compose analysis)
- Whether to include a "quick check" command block at the end of prerequisites

### Deferred Ideas (OUT OF SCOPE)

- Interactive deployment script (deploy.sh) that guides the user through service selection, port checks, /etc/hosts generation, and orchestrated startup
- Port conflict detection script — v2 requirement (DX-02)
- Prerequisite check script (check-prereqs.sh) — v2 requirement (DX-01)
</user_constraints>

---

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|-----------------|
| PREREQ-01 | README documents system requirements (Docker version, RAM 16GB+, disk space, vm.max_map_count) | System requirements values determined from codebase analysis: Docker 20.10+, 16GB RAM minimum, 30GB disk minimum, vm.max_map_count=262144 for OpenSearch in tmail_app. `openssl` and `gettext` (envsubst) are required tools confirmed from wrapper scripts. |
| PREREQ-02 | A working `.env.example` is provided with all required variables documented and sensible defaults | Confirmed: only 3 user-facing variables exist (`BASE_DOMAIN`, `LDAP_BASE_DN`, `MAIL_DOMAIN`). All service credentials are hardcoded in individual compose files — NOT in root `.env`. `.env.example` will be a short, well-commented 3-variable file. |
| PREREQ-03 | An automated script or clear copy-paste block configures all `/etc/hosts` entries | Confirmed: locked decision is copy-paste block (no script). Existing 6-line block in README lines 81-86 is the raw source to reformat — grouped by service with comment labels. Verification: `ping -c1 twake.local` or `ping -c1 auth.twake.local`. |
| PREREQ-04 | Docker registry access requirements are documented (how to login, or public alternatives) | Registry: `docker-registry.linagora.com:5000`. Only 4 LinShare images are private. The skip path — "omit linshare_app, all 8 other service groups work without it" — is the concrete fallback. Locked decision specifies exact framing. |
</phase_requirements>

---

## Summary

Phase 1 is a **documentation-only phase**: no scripts are modified, no Docker containers are started, no infrastructure changes are made. The deliverables are two files — a rewritten README prerequisites section and a new `.env.example` — plus one confirmation that existing `/etc/hosts` and registry guidance will be correctly placed.

The research confirms that the existing codebase is simpler than the phase's original success criteria implied. The `.env` file has exactly 3 variables (not 15+), which makes `.env.example` a short, readable file rather than an overwhelming configuration manifest. All service-internal credentials (PostgreSQL password, MongoDB password, etc.) are hardcoded in their respective compose files — they are not user-facing configuration. This is a POC/dev-only deployment and that design is intentional.

The `/etc/hosts` block already exists in README.md (lines 81-86) as 6 lines covering approximately 40 hostnames. The research confirms these 6 lines are correct and complete — they just need to be reformatted with service group labels to be readable. The registry situation is clear: only LinShare's 4 images require Linagora credentials; all other services use public Docker Hub images.

**Primary recommendation:** Write a crisp prerequisites section in README.md covering: (1) system requirements table, (2) Docker + sudo setup, (3) `.env.example` creation, (4) `/etc/hosts` formatted copy-paste block with verification, (5) registry login with skip path. Then create `.env.example` as a 3-variable file with inline documentation.

---

## Standard Stack

This phase involves no library installation. The "stack" is the project's existing toolchain.

### Required Tools (User Must Have These)

| Tool | Minimum Version | Purpose | How to Verify |
|------|----------------|---------|---------------|
| Docker Engine | 20.10+ | Container runtime | `docker --version` |
| Docker Compose (plugin) | v2.0+ | Service orchestration | `docker compose version` |
| openssl | any recent | Certificate generation (generate-cert.sh) | `openssl version` |
| envsubst | any | Template variable substitution (compose-wrappers) | `envsubst --version` |
| sudo | present | wrapper.sh uses sudo docker compose throughout | `sudo -v` |

**Version notes (HIGH confidence):**
- Docker 20.10.13+ is the minimum for Docker Compose v2 as a CLI plugin (confirmed via search)
- Compose v2 replaces the legacy `docker-compose` (Python) binary — the project uses `docker compose` (space, plugin) throughout
- `envsubst` ships with the `gettext` package on Debian/Ubuntu: `sudo apt install gettext-base`
- Local machine confirmed at Docker 28.4.0 / Compose v2.39.4 — well above minimum

### System Resources

| Resource | Minimum | Recommended | Why |
|----------|---------|-------------|-----|
| RAM | 16 GB | 32 GB | Cassandra (4GB+) + OpenSearch (2-4GB) + 30+ other containers |
| Disk | 30 GB free | 50 GB | Docker image pulls (20-40GB total across all 9 service groups) + build artifacts for chat_app and meet_app |
| CPU | 4 cores | 8 cores | Parallel container startup, build steps |
| Kernel vm.max_map_count | 262144 | 262144 | OpenSearch hard requirement — deployment fails without it |

**Installation:**

No package installations are performed in this phase. The planner should note the following advisory commands for the README:

```bash
# Install envsubst (Ubuntu/Debian)
sudo apt install gettext-base

# Set vm.max_map_count for OpenSearch (survives until next reboot)
sudo sysctl -w vm.max_map_count=262144

# Make vm.max_map_count permanent
echo "vm.max_map_count=262144" | sudo tee -a /etc/sysctl.conf
```

---

## Architecture Patterns

### What This Phase Touches

```
twake-workplace-docker/
├── README.md              ← PRIMARY TARGET: rewrite prerequisites section
├── .env                   ← READ-ONLY: source of truth for variable names/defaults
├── .env.example           ← NEW FILE: create alongside .env
└── wrapper.sh             ← READ-ONLY: reference only for sudo/usage documentation
```

No other files are modified. No directories are created. No scripts are changed.

### Pattern 1: Minimal .env.example

**What:** A 3-variable file mirroring the existing `.env` with inline comment documentation.

**Why only 3 variables:** The `envsubst` pattern in every `compose-wrapper.sh` injects `BASE_DOMAIN`, `LDAP_BASE_DN`, and `MAIL_DOMAIN` from the root `.env` into config templates. All database passwords, API secrets, JWT tokens, and service credentials are hardcoded inside the individual compose files — they are not loaded from root `.env`. This is confirmed by inspecting every `compose-wrapper.sh` across all 9 sub-projects.

**When to use:** This pattern is correct for POC/dev deployments where simplicity matters more than secret management.

**Example:**
```bash
# .env.example — Copy this file to .env and adjust values for your environment.
# Only three variables are needed. All service credentials are pre-configured
# in each service's docker-compose.yml (appropriate for this POC deployment).

# Primary domain. All services will be accessible at *.${BASE_DOMAIN}.
# Default: twake.local (requires /etc/hosts configuration — see README)
BASE_DOMAIN=twake.local

# LDAP base distinguished name. Must be consistent with BASE_DOMAIN.
# For BASE_DOMAIN=twake.local, use dc=twake,dc=local
LDAP_BASE_DN=dc=twake,dc=local

# Mail domain for the TMail service. Typically the same as BASE_DOMAIN.
MAIL_DOMAIN=twake.local
```

### Pattern 2: Grouped /etc/hosts Block

**What:** The existing 6-line hosts block reformatted with service group labels as comments.

**Current state (README.md lines 81-86):** Six lines with no grouping or explanation. Correct and complete but unreadable.

**Target state:** Same 6 lines, prefixed with comment headers indicating which service group each line enables. This helps users diagnose partial /etc/hosts problems later.

**Verification command to append:** `ping -c1 auth.twake.local` — resolves to 127.0.0.1 if the hosts file is configured correctly.

**Example structure:**
```
# Twake Workplace — /etc/hosts entries
# Add all lines below to /etc/hosts (requires sudo)

# Core services (auth, proxy, account management)
127.0.0.1  auth.twake.local oauthcallback.twake.local manager.twake.local ...

# File sharing (LinShare)
127.0.0.1  linshare.twake.local admin-linshare.twake.local upload-request-linshare.twake.local

# [... other groups ...]
```

### Pattern 3: Registry Documentation with Prominent Skip Path

**What:** Two-path registry section: credentials path and skip path side-by-side.

**Context:** Only LinShare requires the private Linagora registry (`docker-registry.linagora.com:5000`). The 4 private images are:
- `linshare-backend:6.5.3`
- `linshare-ui-admin:6.5.3`
- `linshare-ui-user:6.5.3`
- `linshare-ui-upload-request:6.5.3`

**Structure:**
```
**Option A — With Linagora credentials:**
docker login docker-registry.linagora.com:5000
# Enter your username and password when prompted

**Option B — Without Linagora credentials (skip LinShare):**
# Skip the linshare_app step during deployment.
# All other 8 service groups (databases, auth, Meet, Cozy, OnlyOffice,
# Calendar, TMail, Chat) use public images and work without LinShare.
```

### Anti-Patterns to Avoid

- **Overstating .env complexity:** Do NOT document service credentials (PostgreSQL password, MongoDB credentials, etc.) in `.env.example`. They are not in root `.env` and belong in individual compose files. Newcomers who see a 15-variable `.env.example` will think they need to configure credentials they don't.
- **Burying the registry skip path:** The skip path must appear with equal visual weight to the login instruction, not as a footnote. Many external users won't have Linagora credentials.
- **Omitting sudo documentation:** `wrapper.sh` hardcodes `sudo docker compose` everywhere. Users who have Docker Desktop or added themselves to the `docker` group without configuring sudo will be confused when prompted for a password mid-deployment.
- **Keeping /etc/hosts as unlabeled block:** The current block is technically correct but unreadable. Grouping by service makes partial failures debuggable.

---

## Don't Hand-Roll

This phase involves documentation writing. There are no libraries, frameworks, or complex algorithms to hand-roll or avoid.

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Hosts file verification | Custom verification script | `ping -c1 auth.twake.local` one-liner | Simple, universal, no script maintenance |
| Docker version check | Custom check-prereqs.sh | Manual `docker --version` instruction | check-prereqs.sh is explicitly deferred to v2 (DX-01) |
| .env variable validation | Validation script | README comment explaining constraints | Validation script is deferred to v2 (DX-01) |

**Key insight:** All automation deferred to v2. Phase 1 establishes the correct human-readable baseline that automation would later replace.

---

## Common Pitfalls

### Pitfall 1: vm.max_map_count Not Set Before Deployment

**What goes wrong:** OpenSearch (used by tmail_app) requires `vm.max_map_count >= 262144`. The default Linux kernel value is 65530. OpenSearch containers fail at startup with `max virtual memory areas vm.max_map_count [65530] is too low`. tmail_app containers enter a restart loop. This failure happens at Phase 6 but the fix must be documented in Phase 1 prerequisites.

**Why it happens:** OpenSearch's memory-mapped file requirements exceed default Linux kernel settings. This is a well-known OpenSearch/Elasticsearch deployment requirement that's undocumented in the current README.

**How to avoid:** Add `sudo sysctl -w vm.max_map_count=262144` to the prerequisites section. Include the permanent fix (`/etc/sysctl.conf`).

**Warning signs:** `tmail_app` containers restart-looping; OpenSearch logs show the map count error.

---

### Pitfall 2: Docker Group vs sudo Confusion

**What goes wrong:** `wrapper.sh` uses `sudo docker compose` and `sudo docker inspect` throughout. Users who installed Docker via the "add yourself to the docker group" method (standard Docker post-install steps) will not need sudo for `docker` commands — but the wrapper adds `sudo` anyway. On most systems this works fine. On systems without sudo or with passwordless sudo disabled, the wrapper will fail or prompt for a password mid-execution.

**Why it happens:** Scripts were developed on a system requiring sudo. The README never explains this assumption.

**How to avoid:** Document in prerequisites: "wrapper.sh uses sudo for all Docker commands. Ensure you can run `sudo docker info` without error before proceeding." Also mention the docker group alternative.

**Warning signs:** `sudo: docker: command not found` (Docker Desktop without PATH configuration for sudo); password prompts mid-deployment in non-interactive shells.

---

### Pitfall 3: Partial /etc/hosts — Some Services Unreachable

**What goes wrong:** A user adds only some lines from the hosts block (e.g., copies only the first 2 lines). Services appear to start correctly (`docker ps` shows healthy containers) but some URLs fail with "DNS_PROBE_FINISHED_NXDOMAIN" in the browser. This is hard to diagnose without knowing which services map to which hostnames.

**Why it happens:** The current hosts block has no labels indicating which line covers which service. Users don't know which lines are strictly needed.

**How to avoid:** Group by service in the reformatted block. Include a verification command (`ping -c1 auth.twake.local`) to confirm the most critical entry. Note that all lines are required for the full stack.

---

### Pitfall 4: Treating .env.example as Complete Configuration

**What goes wrong:** If `.env.example` mentions variables like `POSTGRES_PASSWORD` or `MONGO_ROOT_PASSWORD` that don't actually exist in root `.env`, newcomers will think they need to configure them and become confused when their changes have no effect.

**Why it happens:** Initial phase description mentioned "15+ variables" — this was incorrect. Only 3 variables are in root `.env`. All service credentials are hardcoded in individual compose files (appropriate for POC).

**How to avoid:** `.env.example` must exactly mirror `.env` — exactly 3 variables. Add a comment explaining that service credentials are managed separately in each service directory's `docker-compose.yml`.

---

### Pitfall 5: Missing gettext-base (envsubst not installed)

**What goes wrong:** When users run `wrapper.sh up -d`, each `compose-wrapper.sh` calls `envsubst` to generate config files from templates. On a minimal Ubuntu/Debian installation, `envsubst` may not be present. The compose-wrapper will fail with `command not found: envsubst`, and the error is cryptic — it doesn't tell the user to install `gettext-base`.

**Why it happens:** `envsubst` ships as part of `gettext-base` on Debian/Ubuntu and `gettext` on RHEL/Fedora — not installed by default on all configurations.

**How to avoid:** Add to prerequisites: "The `gettext` tools must be installed: `sudo apt install gettext-base` (Ubuntu/Debian) or `sudo dnf install gettext` (Fedora/RHEL)."

---

## Code Examples

Verified patterns from direct codebase inspection:

### Existing .env (Source of Truth)

```bash
# Source: .env (lines 1-3, confirmed by direct file read)
BASE_DOMAIN=twake.local
LDAP_BASE_DN=dc=twake,dc=local
MAIL_DOMAIN=twake.local
```

### How envsubst Consumes These Variables

```bash
# Source: twake_db/compose-wrapper.sh pattern (confirmed from ARCHITECTURE.md)
set -a
source ../.env
set +a

envsubst '$BASE_DOMAIN $LDAP_BASE_DN' < ldap/bootstrap/users.ldif.template \
  > ldap/bootstrap/users.ldif
```

Note the single-quoted variable list in `envsubst` — this is intentional. It restricts substitution to only the named variables, preventing corruption of JSON/YAML values that contain `$` for other purposes.

### wrapper.sh sudo Usage Pattern (Confirmed)

```bash
# Source: wrapper.sh lines 49, 56, 75, 79, 100, 143, 145
sudo docker compose --env-file ../.env ps -q
sudo docker inspect --format '{{.Name}}' "$c"
sudo docker inspect -f '{{.State.Health.Status}}' "$c"
```

`sudo` is called on every Docker command in wrapper.sh. This is not configurable without modifying the scripts. Documenting it as a requirement is the correct approach for Phase 1.

### Existing /etc/hosts Block (Raw, to be Reformatted)

```
# Source: README.md lines 81-86
127.0.0.1  linshare.twake.local admin-linshare.twake.local upload-request-linshare.twake.local meet.twake.local onlyoffice.twake.local calendar.twake.local contacts.twake.local account.twake.local excal.twake.local mail.twake.local jmap.twake.local
127.0.0.1  oauthcallback.twake.local manager.twake.local auth.twake.local tcalendar-side-service.twake.local sabre-dav.twake.local
127.0.0.1  user1.twake.local user1-home.twake.local user1-linshare.twake.local user1-drive.twake.local user1-settings.twake.local user1-mail.twake.local user1-chat.twake.local user1-notes.twake.local user1-dataproxy.twake.local
127.0.0.1  user2.twake.local user2-home.twake.local user2-linshare.twake.local user2-drive.twake.local user2-settings.twake.local user2-mail.twake.local user2-chat.twake.local user2-notes.twake.local user2-dataproxy.twake.local
127.0.0.1  user3.twake.local user3-home.twake.local user3-linshare.twake.local user3-drive.twake.local user3-settings.twake.local user3-mail.twake.local user3-chat.twake.local user3-notes.twake.local user3-dataproxy.twake.local
127.0.0.1  chat.twake.local matrix.twake.local tom.twake.local fed.twake.local traefik.twake.local calendar-ng.twake.local
```

The planner should reformat this into labeled groups. Suggested groupings based on service architecture:
- **Auth & proxy:** `auth.twake.local oauthcallback.twake.local manager.twake.local traefik.twake.local`
- **Meet:** `meet.twake.local`
- **LinShare (requires registry):** `linshare.twake.local admin-linshare.twake.local upload-request-linshare.twake.local`
- **Cozy Stack (user workspaces):** `user1.twake.local` through `user3.twake.local` and all their sub-apps
- **OnlyOffice:** `onlyoffice.twake.local`
- **Calendar:** `calendar.twake.local excal.twake.local calendar-ng.twake.local tcalendar-side-service.twake.local sabre-dav.twake.local`
- **TMail:** `mail.twake.local jmap.twake.local`
- **Chat:** `chat.twake.local matrix.twake.local tom.twake.local fed.twake.local`
- **Shared / utility:** `contacts.twake.local account.twake.local`

---

## State of the Art

| Old Approach | Current Approach | Status in This Phase | Impact |
|--------------|------------------|---------------------|--------|
| `docker-compose` (Python, V1) | `docker compose` (plugin, V2) | Document V2 as requirement | wrapper.sh already uses V2 syntax |
| Commit `.env` without `.env.example` | Provide `.env.example` alongside `.env` | Phase 1 creates `.env.example` | Standard practice for Docker projects |
| No system requirements section | Explicit table with versions, RAM, disk | Phase 1 adds to README | Prevents silent first-run failures |
| Registry access undocumented | Full login instructions + skip path | Phase 1 adds to README | Unblocks external users |
| /etc/hosts block with no labels | Grouped, labelled, with verification | Phase 1 reformats README block | Enables per-service debugging |

**Deprecated/outdated in this project:**
- `docker-compose` (Python, hyphenated): The project uses `docker compose` (space-separated plugin). Any README instructions using `docker-compose` would be outdated.
- `version:` field in docker-compose.yml: Compose v2 ignores it. Not relevant to Phase 1 but worth noting if encountered.

---

## Open Questions

1. **sudo passwordless vs prompted**
   - What we know: wrapper.sh uses `sudo` on every Docker call. The README must document this.
   - What's unclear: Should the README recommend passwordless sudo for smoother deployment, or just document that `sudo` prompts are expected?
   - Recommendation: Keep it simple — document that `sudo docker info` must work without error. Users on Docker Desktop can configure it. Do not recommend passwordless sudo (security concern).

2. **vm.max_map_count placement**
   - What we know: OpenSearch in tmail_app requires this kernel parameter. It's a prerequisites concern.
   - What's unclear: Should this appear in the main prerequisites section (it applies to Phase 6) or as a "set this now, you'll need it later" note?
   - Recommendation: Include it in the prerequisites section with a note that it's required for TMail (tmail_app). Better to set it early than to have the user hit a mysterious failure 8 service groups in.

3. **Chat application credentials for `ping` verification**
   - What we know: The verification command is `ping -c1 auth.twake.local` or similar.
   - What's unclear: On some Linux configurations, `ping` may not be installed or may require root.
   - Recommendation: Use `curl -s -o /dev/null -w "%{http_code}" http://auth.twake.local` as backup, but `ping -c1 auth.twake.local` is the simpler primary.

---

## Validation Architecture

### Test Framework

This phase involves only documentation and file creation. There is no application code, no test framework, and no automated test suite appropriate for this phase.

| Property | Value |
|----------|-------|
| Framework | None — documentation-only phase |
| Config file | N/A |
| Quick run command | Manual validation: follow the README prerequisites section |
| Full suite command | N/A |

### Phase Requirements → Test Map

| Req ID | Behavior | Test Type | Automated Command | File Exists? |
|--------|----------|-----------|-------------------|-------------|
| PREREQ-01 | README has system requirements section | Manual inspection | N/A — eyeball README | ❌ Wave 0: verify after writing |
| PREREQ-02 | `.env.example` exists with 3 documented variables | Manual inspection | `test -f .env.example && grep BASE_DOMAIN .env.example` | ❌ Wave 0: file created in this phase |
| PREREQ-03 | /etc/hosts block present, grouped, with verification command | Manual inspection | N/A — eyeball README | ❌ Wave 0: verify after writing |
| PREREQ-04 | Registry login + skip path documented | Manual inspection | N/A — eyeball README | ❌ Wave 0: verify after writing |

**All phase requirements are manual-only tests** because they are documentation quality gates, not functional software tests. Validation is: "does a newcomer reading this README have all the information they need?"

### Sampling Rate

- **Per task commit:** Manual review of changed file
- **Per wave merge:** Read through complete prerequisites section as a new user would
- **Phase gate:** A human can follow the prerequisites section from scratch and confirm their environment before touching Docker

### Wave 0 Gaps

- [ ] `.env.example` — new file, created in this phase's implementation
- [ ] README.md prerequisites section — rewritten in this phase's implementation

*(No test infrastructure gaps — this phase has no automated tests by design.)*

---

## Sources

### Primary (HIGH confidence)

- Direct file read: `/home/ben/Dev-local/twake-workplace-docker/.env` — confirmed exactly 3 variables
- Direct file read: `/home/ben/Dev-local/twake-workplace-docker/wrapper.sh` — confirmed `sudo docker compose` usage throughout, confirmed START_ORDER and REPOS arrays
- Direct file read: `/home/ben/Dev-local/twake-workplace-docker/README.md` — confirmed current prerequisites section, /etc/hosts block (lines 81-86), registry mention
- `.planning/research/PITFALLS.md` — verified registry images (Pitfall 2), /etc/hosts requirements (Pitfall 5), sudo issue (Pitfall 6), vm.max_map_count (Pitfall 10)
- `.planning/research/ARCHITECTURE.md` — confirmed envsubst variable injection pattern, confirmed 3-variable root .env scope
- `.planning/research/FEATURES.md` — feature dependency graph, .env.example requirements
- `.planning/codebase/STACK.md` — confirmed Docker/Compose platform requirements
- `.planning/phases/01-prerequisites/01-CONTEXT.md` — user locked decisions

### Secondary (MEDIUM confidence)

- WebSearch: Docker Compose V2 minimum Docker Engine requirement — Docker 20.10.13+ (cross-referenced with local machine running 28.4.0 / Compose v2.39.4)
- `.planning/codebase/CONCERNS.md` — technical debt patterns (relevant as context, not blocking for Phase 1)

---

## Metadata

**Confidence breakdown:**
- Standard stack (required tools): HIGH — confirmed by direct file inspection of wrapper.sh, compose-wrapper.sh scripts across all sub-projects
- .env variable count: HIGH — confirmed by direct read of root .env (exactly 3 lines)
- /etc/hosts block content: HIGH — confirmed by direct read of README.md lines 81-86
- Registry details: HIGH — confirmed from PITFALLS.md (4 specific images with registry URL)
- System requirements (RAM/disk values): MEDIUM — derived from Pitfall 10 (Cassandra/OpenSearch requirements) and FEATURES.md; not from an official Linagora specification
- vm.max_map_count value (262144): HIGH — standard OpenSearch/Elasticsearch requirement, confirmed in PITFALLS.md

**Research date:** 2026-03-20
**Valid until:** 2026-06-20 (stable domain — Docker Compose conventions change slowly; OpenSearch requirements are stable)
