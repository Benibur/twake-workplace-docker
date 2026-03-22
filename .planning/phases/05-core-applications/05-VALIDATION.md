---
phase: 5
slug: core-applications
status: draft
nyquist_compliant: false
wave_0_complete: false
created: 2026-03-22
---

# Phase 5 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | Shell commands (docker inspect, curl, grep) — infrastructure phase |
| **Config file** | none |
| **Quick run command** | `for app in onlyoffice_app meet_app calendar_app; do docker compose -f $app/docker-compose.yml ps --format "table {{.Name}}\t{{.Status}}"; done` |
| **Full suite command** | `curl -sk -o /dev/null -w '%{http_code}' https://onlyoffice.twake.local && curl -sk -o /dev/null -w '%{http_code}' https://meet.twake.local && curl -sk -o /dev/null -w '%{http_code}' https://calendar.twake.local` |
| **Estimated runtime** | ~3 seconds |

---

## Sampling Rate

- **After every task commit:** Check affected app containers healthy
- **After every plan wave:** Full suite (all 3 apps + URLs)
- **Before `/gsd:verify-work`:** Full suite must pass
- **Max feedback latency:** 3 seconds

---

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|-----------|-------------------|-------------|--------|
| 05-01-01 | 01 | 1 | DEPLOY-05 | inspect+curl | `docker compose -f onlyoffice_app/docker-compose.yml ps && curl -sk https://onlyoffice.twake.local` | n/a | pending |
| 05-01-02 | 01 | 1 | DEPLOY-04 | grep | `grep -q 'LinShare.*skip\|LinShare.*registry' README.md` | n/a | pending |
| 05-02-01 | 02 | 2 | DEPLOY-03 | inspect+curl | `docker compose -f meet_app/docker-compose.yml ps && curl -sk https://meet.twake.local` | n/a | pending |
| 05-02-02 | 02 | 2 | DEPLOY-06 | inspect+curl | `docker compose -f calendar_app/docker-compose.yml ps && curl -sk https://calendar.twake.local` | n/a | pending |

---

## Wave 0 Requirements

- Existing infrastructure covers all phase requirements (infra deployment phase).

---

## Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| OnlyOffice UI loads in browser | DEPLOY-05 | Browser rendering | Open https://onlyoffice.twake.local |
| Meet UI loads in browser | DEPLOY-03 | Browser rendering | Open https://meet.twake.local |
| Calendar UI loads in browser | DEPLOY-06 | Browser rendering | Open https://calendar.twake.local |
| LinShare skip path is clear | DEPLOY-04 | Subjective quality | Read README LinShare step as newcomer |

---

## Validation Sign-Off

- [ ] All tasks have automated verify or Wave 0 dependencies
- [ ] Sampling continuity: no 3 consecutive tasks without automated verify
- [ ] Wave 0 covers all MISSING references
- [ ] No watch-mode flags
- [ ] Feedback latency < 3s
- [ ] `nyquist_compliant: true` set in frontmatter

**Approval:** pending
