# Phase 2: SSL & Network Foundation - Context

**Gathered:** 2026-03-20
**Status:** Ready for planning

<domain>
## Phase Boundary

SSL certificates are documented and the CA is trusted in the browser before any service starts. The Docker network is created with clear documentation. This phase updates the README deployment instructions section — no containers are started yet.

</domain>

<decisions>
## Implementation Decisions

### Certificate generation timing
- Let `compose-wrapper.sh` handle cert auto-generation (lines 23-27 check for missing certs and run `generate-cert.sh` automatically)
- Do NOT add a manual `generate-cert.sh` step to the README
- Document in the README that certs are auto-generated on first `twake_auth` startup, so users know what's happening
- The CA trust step must appear in the README AFTER explaining that certs exist (or will be generated) but BEFORE any service startup

### CA trust method
- Browser-only trust (no system-wide `update-ca-certificates`)
- Document import instructions for both Chrome and Firefox on Linux
- The cert to import is `twake_auth/traefik/ssl/root-ca.pem` (or `root-ca.crt`)
- This step must appear BEFORE any `docker compose up` in the README flow

### Network creation
- Keep the existing `docker network create twake-network --subnet=172.27.0.0/16` command
- Document that the "network already exists" error is normal and can be ignored on subsequent runs
- Do NOT make the command silent with `2>/dev/null || true` — better to explain the expected behavior

### Pre-existing certificates
- Document both options for the user:
  - Option A: Use the certs already in the repo (simplest, works out of the box)
  - Option B: Regenerate by deleting `twake_auth/traefik/ssl/*.pem *.key *.crt *.csr` and letting compose-wrapper.sh regenerate on next startup
- Neither option is "recommended" — present as equal choices

### Claude's Discretion
- Exact README structure and ordering of SSL/network sections
- Whether to add a verification command (`openssl verify`) after cert trust
- How to phrase the "certs are auto-generated" explanation

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Certificate infrastructure
- `twake_auth/generate-cert.sh` — Generates root CA + wildcard server cert for `*.BASE_DOMAIN`
- `twake_auth/compose-wrapper.sh` — Lines 23-27: auto-generates certs if missing; line 31: starts docker compose; lines 33-36: restarts reverse-proxy after cert regen
- `twake_auth/traefik/ssl/` — Directory containing pre-generated certs (root-ca.pem, root-ca.crt, root-ca.key, twake-server.pem, twake-server.key, twake-server-fullchain.pem)

### Current README
- `README.md` — Lines 91-97: current network creation section; lines 217-238: current "Quick Start Guide" with cert trust info (to be moved earlier)

### Research
- `.planning/research/PITFALLS.md` — Self-signed CA trust issues, two-level trust requirement (OS/browser + containers)
- `.planning/research/ARCHITECTURE.md` — Three-layer startup dependency chain, SSL cert filesystem dependencies

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- `generate-cert.sh` — Already functional, generates root CA + server cert with SAN for `*.BASE_DOMAIN`
- `compose-wrapper.sh` — Already handles auto-generation + reverse-proxy restart
- Pre-existing certs in `traefik/ssl/` — Can be used directly without regeneration

### Established Patterns
- `compose-wrapper.sh` sources `../.env` for `BASE_DOMAIN` — cert generation depends on this being set first (Phase 1 covers this)
- Certs are bind-mounted by downstream services (LinShare, OnlyOffice, Synapse) from `../twake_auth/traefik/ssl/`

### Integration Points
- README.md is the primary file to modify — rewrite the deployment instructions to add SSL/network steps before service startup
- No script modifications needed — the tooling already works; only documentation is missing

</code_context>

<specifics>
## Specific Ideas

- The README currently has cert trust instructions buried in "Quick Start Guide" after deployment — move them before deployment
- Network creation is documented but the error handling for "already exists" is not

</specifics>

<deferred>
## Deferred Ideas

None — discussion stayed within phase scope

</deferred>

---

*Phase: 02-ssl-network-foundation*
*Context gathered: 2026-03-20*
