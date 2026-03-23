---
phase: 6
slug: remaining-applications
status: draft
nyquist_compliant: false
wave_0_complete: false
created: 2026-03-23
---

# Phase 6 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | Shell commands (docker inspect, curl, grep) — infrastructure deployment phase |
| **Config file** | none |
| **Quick run command** | `docker ps --filter status=restarting --format "{{.Names}}" \| wc -l` |
| **Full suite command** | `curl -sk -o /dev/null -w '%{http_code}' https://mail.twake.local && curl -sk -o /dev/null -w '%{http_code}' https://user1.twake.local && curl -sk -o /dev/null -w '%{http_code}' https://chat.twake.local/web/` |
| **Estimated runtime** | ~3 seconds |

---

## Sampling Rate

- **After every task commit:** Check affected containers healthy
- **After every plan wave:** Full suite (all 3 apps + crash loop check)
- **Before `/gsd:verify-work`:** Full suite must pass, zero restarting containers
- **Max feedback latency:** 3 seconds

---

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Test Type | Automated Command | Status |
|---------|------|------|-------------|-----------|-------------------|--------|
| 06-01-01 | 01 | 1 | DEPLOY-10 | grep | `grep -c "linshare_app" wrapper.sh` + `grep "exec -i" chat_app/compose-wrapper.sh` | pending |
| 06-01-02 | 01 | 1 | DEPLOY-07 | curl+grep | `curl -sk https://mail.twake.local` + `grep "wrapper.sh up -d tmail_app" README.md` | pending |
| 06-02-01 | 02 | 2 | DEPLOY-08, DEPLOY-09 | curl+grep | `curl -sk https://user1.twake.local` + `curl -sk https://chat.twake.local/web/` | pending |
| 06-02-02 | 02 | 2 | DEPLOY-10 | docker | `docker ps --filter status=restarting --format "{{.Names}}" \| wc -l` | pending |

---

## Wave 0 Requirements

- Existing infrastructure covers all phase requirements (deployment phase — manual smoke testing).

---

## Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| TMail web UI loads | DEPLOY-07 | Browser rendering | Open https://mail.twake.local |
| Cozy home loads with iframes | DEPLOY-08 | Iframe rendering + CA trust | Open https://user1.twake.local, check iframes visible |
| Chat web UI loads | DEPLOY-09 | Browser rendering | Open https://chat.twake.local/web/ |
| No containers in crash loops | DEPLOY-10 | Stability over time | Run `docker ps` twice, 60s apart |

---

## Validation Sign-Off

- [ ] All tasks have automated verify or Wave 0 dependencies
- [ ] Sampling continuity: no 3 consecutive tasks without automated verify
- [ ] Wave 0 covers all MISSING references
- [ ] No watch-mode flags
- [ ] Feedback latency < 3s
- [ ] `nyquist_compliant: true` set in frontmatter

**Approval:** pending
