---
phase: 3
slug: database-layer
status: draft
nyquist_compliant: false
wave_0_complete: false
created: 2026-03-20
---

# Phase 3 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | Shell commands (docker inspect, docker compose ps, grep) — infrastructure phase, no code tests |
| **Config file** | none |
| **Quick run command** | `sudo docker compose -f twake_db/docker-compose.yml ps --format "table {{.Name}}\t{{.Status}}"` |
| **Full suite command** | `for c in ldap postgres visio-valkey couchdb mongodb rabbitmq cassandra minio; do sudo docker inspect -f '{{.State.Health.Status}}' $c; done` |
| **Estimated runtime** | ~2 seconds |

---

## Sampling Rate

- **After every task commit:** Run quick health check on affected containers
- **After every plan wave:** Run full suite (all 8 containers healthy)
- **Before `/gsd:verify-work`:** Full suite must show all healthy
- **Max feedback latency:** 2 seconds

---

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|-----------|-------------------|-------------|--------|
| 03-01-01 | 01 | 1 | DEPLOY-01 | inspect | `sudo docker inspect -f '{{.State.Health.Status}}' cassandra` | n/a | pending |
| 03-01-01 | 01 | 1 | DEPLOY-01 | inspect | `sudo docker inspect -f '{{.State.Health.Status}}' postgres` | n/a | pending |
| 03-01-01 | 01 | 1 | DEPLOY-01 | grep | `grep -q 'max_attempts=80' wrapper.sh` | n/a | pending |
| 03-01-02 | 01 | 1 | DEPLOY-01 | grep | `grep -q 'wrapper.sh up -d twake_db' README.md` | n/a | pending |

*Status: pending · green · red · flaky*

---

## Wave 0 Requirements

- Existing infrastructure covers all phase requirements (infra deployment phase — no test framework needed).

---

## Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| All 8 containers stay healthy for 60s | DEPLOY-01 | Requires time-based observation | Run `docker compose ps` twice, 60s apart, verify no status changes |
| README step is clear for newcomer | DEPLOY-01 | Subjective quality | Read the updated Step 1 as a newcomer |

---

## Validation Sign-Off

- [ ] All tasks have automated verify or Wave 0 dependencies
- [ ] Sampling continuity: no 3 consecutive tasks without automated verify
- [ ] Wave 0 covers all MISSING references
- [ ] No watch-mode flags
- [ ] Feedback latency < 2s
- [ ] `nyquist_compliant: true` set in frontmatter

**Approval:** pending
