---
phase: 4
slug: auth-proxy-layer
status: draft
nyquist_compliant: false
wave_0_complete: false
created: 2026-03-22
---

# Phase 4 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | Shell commands (docker inspect, curl, ss) — infrastructure phase |
| **Config file** | none |
| **Quick run command** | `docker compose -f twake_auth/docker-compose.yml ps --format "table {{.Name}}\t{{.Status}}"` |
| **Full suite command** | `for c in lemonldap-ng reverse-proxy docker-socket; do docker inspect -f '{{.State.Health.Status}}' $c; done && curl -sk https://auth.twake.local -o /dev/null -w '%{http_code}'` |
| **Estimated runtime** | ~3 seconds |

---

## Sampling Rate

- **After every task commit:** Check affected containers healthy
- **After every plan wave:** Full suite (3 containers + 3 URLs)
- **Before `/gsd:verify-work`:** Full suite must pass
- **Max feedback latency:** 3 seconds

---

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|-----------|-------------------|-------------|--------|
| 04-01-01 | 01 | 1 | DEPLOY-02 | inspect+curl | `docker inspect -f '{{.State.Health.Status}}' reverse-proxy && curl -sk https://auth.twake.local` | n/a | pending |
| 04-01-02 | 01 | 1 | DEPLOY-02 | grep | `grep -q 'wrapper.sh up -d twake_auth' README.md` | n/a | pending |

---

## Wave 0 Requirements

- Existing infrastructure covers all phase requirements (infra deployment phase).

---

## Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| 3 URLs accessible in browser | DEPLOY-02 | Browser rendering + CA trust | Open https://auth.twake.local, https://manager.twake.local, https://traefik.twake.local |
| Login works with user1/user1 | DEPLOY-02 | Interactive form submission | Login at https://auth.twake.local with user1/user1, verify success |
| Port conflict docs are clear | DEPLOY-02 | Subjective quality | Read README Step 2 port conflict section as newcomer |

---

## Validation Sign-Off

- [ ] All tasks have automated verify or Wave 0 dependencies
- [ ] Sampling continuity: no 3 consecutive tasks without automated verify
- [ ] Wave 0 covers all MISSING references
- [ ] No watch-mode flags
- [ ] Feedback latency < 3s
- [ ] `nyquist_compliant: true` set in frontmatter

**Approval:** pending
