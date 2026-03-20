# Phase 2: SSL & Network Foundation - Research

**Researched:** 2026-03-20
**Domain:** README documentation — SSL/CA trust instructions and Docker network setup
**Confidence:** HIGH — all findings grounded in direct codebase inspection

---

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions

- **Certificate generation timing:** Let `compose-wrapper.sh` handle cert auto-generation. Do NOT add a manual `generate-cert.sh` step to the README. Document that certs are auto-generated on first `twake_auth` startup. The CA trust step must appear in the README AFTER explaining that certs exist (or will be generated) but BEFORE any service startup.
- **CA trust method:** Browser-only trust (no system-wide `update-ca-certificates`). Document import instructions for both Chrome and Firefox on Linux. The cert to import is `twake_auth/traefik/ssl/root-ca.pem` (or `root-ca.crt`). This step must appear BEFORE any `docker compose up` in the README flow.
- **Network creation:** Keep the existing `docker network create twake-network --subnet=172.27.0.0/16` command. Document that the "network already exists" error is normal and can be ignored on subsequent runs. Do NOT make the command silent with `2>/dev/null || true`.
- **Pre-existing certificates:** Document both options with equal weight — Option A: use certs already in the repo, Option B: regenerate by deleting `twake_auth/traefik/ssl/*.pem *.key *.crt *.csr`.

### Claude's Discretion

- Exact README structure and ordering of SSL/network sections
- Whether to add a verification command (`openssl verify`) after cert trust
- How to phrase the "certs are auto-generated" explanation

### Deferred Ideas (OUT OF SCOPE)

None — discussion stayed within phase scope
</user_constraints>

---

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|-----------------|
| SSL-01 | README documents when and how SSL certificates are generated (which script, which step) | `compose-wrapper.sh` lines 23-27 handle auto-generation; `generate-cert.sh` is the actual generator — both fully inspected |
| SSL-02 | CA trust instructions (OS + browser) appear BEFORE any service startup steps | Current README has trust info at line 337 (after `docker compose up` steps at line 219); must move earlier |
</phase_requirements>

---

## Summary

Phase 2 is a pure README documentation task. No scripts need modification — the tooling already works correctly. The only changes are to the `README.md` file to restructure the deployment instructions so that SSL context and CA browser-trust steps appear before any `docker compose up` command.

The certs already exist in the repository (`twake_auth/traefik/ssl/`). The existing server cert is valid, signed by the repo's root CA, and verified working (`openssl verify` returns OK). The `compose-wrapper.sh` auto-generates certs if they are missing before starting services. The README currently buries the CA trust instructions in a "Quick Start Guide" section at the very end (line 337+), well after the service startup steps (line 219+). This violates the "newbie rule": the user would encounter TLS errors in the browser before ever reading the trust instructions.

**Primary recommendation:** Insert a new "SSL Certificates & CA Trust" section into the README between the Prerequisites section and the Deployment Instructions section. Follow it with the Docker Network section. Both must precede any `docker compose up` step.

---

## Standard Stack

This phase has no new library dependencies. The tools involved are already present on the deployer's machine (documented in Prerequisites):

| Tool | Purpose | Already Required |
|------|---------|-----------------|
| `openssl` | Cert inspection and verification command | Yes — listed in system requirements table |
| Chrome/Chromium | Browser cert import (Settings > Privacy > Security > Manage certificates) | User's browser |
| Firefox | Browser cert import (Settings > Privacy > Security > View Certificates) | User's browser |

**Installation:** None required.

---

## Architecture Patterns

### What Already Exists (Verified by Direct Inspection)

**Cert files present in repo (`twake_auth/traefik/ssl/`):**

```
root-ca.key          — Root CA private key (4096-bit RSA)
root-ca.pem          — Root CA certificate (self-signed, 10-year validity)
root-ca.crt          — Copy of root-ca.pem (different extension, same content)
twake-server.key     — Server private key (2048-bit RSA)
twake-server.csr     — Certificate signing request (intermediate artifact)
twake-server.pem     — Server certificate (signed by root CA, 825-day validity)
twake-server-fullchain.pem — Concatenation: twake-server.pem + root-ca.pem
```

**Verified cert state:**
```
subject=C=TN, O=Twake, OU=Server, CN=*.twake.local
issuer=C=TN, O=Twake, OU=RootCA, CN=Twake Root CA
notBefore=Mar  4 11:35:49 2026 GMT
notAfter=Jun  6 11:35:49 2028 GMT
openssl verify: twake-server.pem: OK
```

**Auto-generation logic (`compose-wrapper.sh` lines 23-27):**
```bash
if [ ! -f "traefik/ssl/twake-server.pem" ] || [ ! -f "traefik/ssl/root-ca.crt" ]; then
  echo "Creating certs..."
  ./generate-cert.sh
  CERTS_REGENERATED=true
fi
```
Trigger condition: either `twake-server.pem` or `root-ca.crt` is missing. If regenerated, `compose-wrapper.sh` also restarts `reverse-proxy` after `docker compose up` (lines 33-36).

**`generate-cert.sh` dependency:** Sources `../.env` for `BASE_DOMAIN`. Phase 1 must be complete (`.env` must exist) before cert generation can succeed.

### README Structure — Current State

```
README.md
├── Architecture Overview (line 1)
├── Prerequisites (line 73)
│   ├── System Requirements
│   ├── Kernel Configuration
│   ├── Docker Permissions
│   ├── Environment Variables
│   ├── /etc/hosts Configuration
│   └── Docker Registry Access
├── Deployment Instructions (line 209)      <-- network create here (line 211)
│   ├── 1. Create the Network (line 211)
│   └── 2. Start Services (line 219)        <-- docker compose up here
│       ├── Step 1: Start Databases
│       ├── Step 2: Start Auth & Proxy      <-- certs auto-generated HERE
│       └── Steps 3-9: remaining services
└── Quick Start Guide (line 333)            <-- CA trust buried HERE (line 337)
    └── Browser self-signed certificate
```

**The problem:** CA trust step (line 337) is after `docker compose up` steps (line 219). User starts services, hits TLS errors, then scrolls back to find the trust instructions.

### README Structure — Target State

```
README.md
├── Architecture Overview
├── Prerequisites (existing — Phase 1 output)
├── SSL Certificates & CA Trust  [NEW SECTION — Phase 2]
│   ├── About the certificates
│   ├── Option A: Use existing certs
│   ├── Option B: Regenerate certs
│   ├── Trust the CA in Chrome
│   └── Trust the CA in Firefox
├── Docker Network Setup  [MOVED FROM Deployment Instructions]
│   └── docker network create twake-network --subnet=172.27.0.0/16
│       (with "already exists" error explanation)
└── Deployment Instructions (service startup steps follow)
```

### Anti-Patterns to Avoid

- **Hiding the "already exists" error without explanation:** Do not use `docker network create ... 2>/dev/null || true`. Silencing errors confuses users who see different output on first vs. subsequent runs. Instead: show the command as-is and document that the error on re-run is expected.
- **System-wide CA trust:** Do not add `sudo cp root-ca.crt /usr/local/share/ca-certificates/ && sudo update-ca-certificates` instructions. This is browser-only trust (locked decision).
- **Telling users to run `generate-cert.sh` manually:** The script must be run from `twake_auth/` directory (it sources `../.env` by relative path). Users who run it from the wrong directory get `No such file or directory`. The auto-generation via `compose-wrapper.sh` avoids this entirely.

---

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Cert generation | Custom openssl commands in README | `generate-cert.sh` (already exists) | Script handles SAN extension, fullchain assembly, and `root-ca.crt` copy correctly |
| Idempotent network creation | `|| true` or conditional logic | Plain command + prose explanation | Explanation is clearer for newcomers; `|| true` hides information |
| CA trust automation | Platform-specific shell script | Manual browser import instructions | Cross-browser automation is brittle; Chrome and Firefox have different cert stores |

**Key insight:** This phase adds zero new tooling. All complexity is in documentation order, not implementation.

---

## Common Pitfalls

### Pitfall 1: CA Trust After Service Startup (Current Bug)
**What goes wrong:** Browser hits `https://auth.twake.local` before CA is trusted; gets `NET::ERR_CERT_AUTHORITY_INVALID`. Cozy iframes silently break even after trusting the cert if the browser had already cached the rejection.
**Why it happens:** Trust instructions are currently in "Quick Start Guide" (post-startup), not in the deployment prerequisites.
**How to avoid:** Trust step must be a numbered section that appears before any `docker compose up` step in the README.
**Warning signs:** Browser shows security warning on first access; Cozy embeds (LinShare, TMail, Chat) show blank panels even after services are running.

### Pitfall 2: Firefox Requires Separate Cert Store
**What goes wrong:** User follows Chrome instructions, trusts the cert in the OS store, but Firefox still rejects it because Firefox maintains its own NSS certificate store.
**Why it happens:** On Linux, Firefox does not use the system certificate store by default.
**How to avoid:** Document Firefox-specific import steps separately. Firefox path: Settings > Privacy & Security > View Certificates > Authorities tab > Import > select `root-ca.pem`.
**Warning signs:** Chrome works but Firefox shows certificate error at `auth.twake.local`.

### Pitfall 3: Cert Regeneration Invalidates Browser Trust
**What goes wrong:** User uses Option B (regenerate certs), starts services, but forgot to re-trust the new root CA in the browser. They already trusted the old CA. New certs have a different key pair — old trust is invalid.
**Why it happens:** Cert regeneration creates a new root CA with a new key; the browser's stored trust is for the old CA's public key.
**How to avoid:** Document that after Option B regeneration, the browser CA trust step must be repeated with the newly generated `root-ca.pem`.

### Pitfall 4: Chrome "Manage Certificates" Location Varies by OS/Version
**What goes wrong:** Chrome on Linux may show OS-level cert management (referring to system store) instead of a built-in UI. On some Linux Chrome builds, the certificate manager UI is at `chrome://settings/certificates` but delegates to the OS NSS database.
**Why it happens:** Chrome on Linux uses the system NSS store or a user-level NSS database (`~/.pki/nssdb`), not the OS-wide store.
**How to avoid:** For Chrome on Linux, document the correct path: Settings > Privacy and security > Security > Manage certificates > Authorities > Import. If that delegates to system NSS, note that the user may need to use `certutil` for Chrome on Linux.
**Confidence:** MEDIUM — Chrome on Linux cert management varies by distribution and Chrome version. This is a known complexity.

### Pitfall 5: Network "Already Exists" Error Scares Newcomers
**What goes wrong:** User runs `docker network create twake-network --subnet=172.27.0.0/16` on a second deployment attempt and sees:
```
Error response from daemon: network with name twake-network already exists
```
Without context, this looks like a failure.
**Why it happens:** `docker network create` is not idempotent; it errors if the network already exists.
**How to avoid:** Explain in the README, immediately after the command block, that this error on subsequent runs is normal and expected. The network already exists from the first run — this is correct behavior.

---

## Code Examples

Verified patterns from direct codebase inspection:

### Cert Verification Command (post-trust validation)
```bash
# Run from project root after trusting the CA
openssl verify -CAfile twake_auth/traefik/ssl/root-ca.pem \
  twake_auth/traefik/ssl/twake-server.pem
# Expected output: twake_auth/traefik/ssl/twake-server.pem: OK
```
Source: Verified running against actual repo certs — returns OK.

### Regenerate Certs (Option B)
```bash
# From project root — delete existing certs
rm twake_auth/traefik/ssl/*.pem \
   twake_auth/traefik/ssl/*.key \
   twake_auth/traefik/ssl/*.crt \
   twake_auth/traefik/ssl/*.csr
# Certs will be regenerated automatically when twake_auth starts
```
Source: `compose-wrapper.sh` lines 23-27 — triggers on missing `twake-server.pem` or `root-ca.crt`.

### Docker Network Creation (with expected idempotent behavior)
```bash
docker network create twake-network --subnet=172.27.0.0/16
# On first run: outputs the network ID (long hex string)
# On subsequent runs: "Error response from daemon: network with name twake-network already exists"
# The error on subsequent runs is expected — the network already exists and is correct.
```
Source: Direct inspection of `README.md` line 216 and `ARCHITECTURE.md` Pattern 1.

### Chrome on Linux — Import CA Certificate
```
Chrome > Settings > Privacy and security > Security > Manage certificates
> Authorities tab > Import > select twake_auth/traefik/ssl/root-ca.pem
> Check "Trust this certificate for identifying websites" > OK
Restart Chrome.
```

### Firefox on Linux — Import CA Certificate
```
Firefox > Settings > Privacy & Security > (scroll to Security section)
> View Certificates > Authorities tab > Import
> select twake_auth/traefik/ssl/root-ca.pem
> Check "Trust this CA to identify websites" > OK
```

---

## State of the Art

This phase involves no library choices. The following table describes the documentation evolution:

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| CA trust at end of README (post-startup) | CA trust before first `docker compose up` | This phase | Eliminates all browser TLS errors during deployment |
| Network create with no error explanation | Network create with "already exists" note | This phase | Eliminates user confusion on second run |
| No cert-state context for user | Two options (use existing vs. regenerate) documented | This phase | User understands what state they're in before starting services |

---

## Validation Architecture

### Test Framework

| Property | Value |
|----------|-------|
| Framework | None — this phase is documentation-only |
| Config file | N/A |
| Quick run command | `openssl verify -CAfile twake_auth/traefik/ssl/root-ca.pem twake_auth/traefik/ssl/twake-server.pem` |
| Full suite command | Same as quick run — only one automated check applies |

### Phase Requirements → Test Map

| Req ID | Behavior | Test Type | Automated Command | File Exists? |
|--------|----------|-----------|-------------------|-------------|
| SSL-01 | README documents cert generation timing and mechanism | manual | `grep -n "auto-generated\|compose-wrapper\|generate-cert" README.md` | ✅ README.md |
| SSL-02 | CA trust instructions appear before any `docker compose up` in README | manual | `grep -n "Trust\|root-ca\|docker compose up\|docker network create" README.md` (verify line order) | ✅ README.md |
| SSL-02 (cert chain) | `openssl verify` returns OK on the cert files | automated | `openssl verify -CAfile twake_auth/traefik/ssl/root-ca.pem twake_auth/traefik/ssl/twake-server.pem` | ✅ certs exist |

### Sampling Rate

- **Per task commit:** `openssl verify -CAfile twake_auth/traefik/ssl/root-ca.pem twake_auth/traefik/ssl/twake-server.pem`
- **Per wave merge:** Same — only one automated check applies; manual README review confirms section ordering
- **Phase gate:** openssl verify returns OK + manual review confirms CA trust section precedes all `docker compose up` steps

### Wave 0 Gaps

None — no test infrastructure required for this documentation-only phase. The single automated verification (`openssl verify`) uses tools already required in the system prerequisites.

---

## Open Questions

1. **Chrome on Linux cert import path**
   - What we know: Chrome on Linux can use either the built-in certificate manager at `chrome://settings/certificates` or delegate to the OS NSS database at `~/.pki/nssdb` depending on the distro/Chrome version
   - What's unclear: Whether the Settings UI path works on all common Linux distributions (Ubuntu, Fedora, Arch) without needing `certutil`
   - Recommendation: Document the Settings UI path as primary. Add a note that if Settings > Security does not show a "Manage certificates" option, the user can navigate directly to `chrome://settings/certificates`.

2. **Whether to add `openssl verify` as a README step**
   - What we know: This is marked as Claude's discretion in CONTEXT.md. The command verifies the cert chain without starting any services — a good sanity check.
   - What's unclear: Whether adding a verification step adds value for a newcomer vs. adding friction
   - Recommendation: Include it. The success criteria for this phase explicitly includes `openssl verify -CAfile <ca-cert> <service-cert>` returning OK — including it as a verification step in the README makes the phase self-documenting and satisfies SSL-01 explicitly.

---

## Sources

### Primary (HIGH confidence)

- Direct inspection: `twake_auth/generate-cert.sh` — cert generation script, exact parameters verified
- Direct inspection: `twake_auth/compose-wrapper.sh` lines 23-27, 33-36 — auto-generation trigger and reverse-proxy restart logic
- Direct inspection: `twake_auth/traefik/ssl/` directory listing — all 7 cert files confirmed present
- Direct inspection: `README.md` lines 91-97, 209-217, 333-359 — current network and CA trust sections
- Live verification: `openssl x509` + `openssl verify` run against actual cert files — chain valid, dates current
- `.planning/research/PITFALLS.md` — Pitfall 3 (self-signed CA trust) and Pitfall 4 (subnet conflict) — HIGH confidence, codebase-verified
- `.planning/research/ARCHITECTURE.md` — Pattern 1 (shared network), Pattern 4 (cross-project SSL mounts) — HIGH confidence

### Secondary (MEDIUM confidence)

- Firefox certificate import procedure — standard NSS store behavior, consistent across Firefox versions on Linux
- Chrome on Linux cert import — `chrome://settings/certificates` path verified in general knowledge; exact UI may vary by distro

### Tertiary (LOW confidence)

- Chrome `certutil` fallback for distributions where Settings UI is absent — not verified against specific distros

---

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH — no new dependencies; all tools already in prerequisites
- Architecture: HIGH — grounded in direct codebase + live cert verification
- Pitfalls: HIGH (browser-specific) / MEDIUM (Chrome Linux UI path)

**Research date:** 2026-03-20
**Valid until:** 2026-06-20 (stable — cert files, scripts, and browser import UI change infrequently)
