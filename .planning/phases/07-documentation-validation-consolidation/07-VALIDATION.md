---
phase: 7
slug: documentation-validation-consolidation
status: draft
nyquist_compliant: false
wave_0_complete: false
created: 2026-03-23
---

# Phase 7 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | Shell commands (grep, test, docker ps, curl) — documentation + validation phase |
| **Config file** | none |
| **Quick run command** | `grep -q "## Troubleshooting" README.md && test -f AUDIT-REPORT.md && echo "PASS"` |
| **Full suite command** | `grep -c "^127.0.0.1" README.md && grep -q "## Troubleshooting" README.md && test -f AUDIT-REPORT.md && docker ps --filter status=restarting --format "{{.Names}}" \| wc -l` |
| **Estimated runtime** | ~2 seconds (doc checks) + 30-60 min (clean redeploy in Plan 02) |

---

## Sampling Rate

- **After every task commit:** Run grep checks on modified docs
- **After every plan wave:** Full doc verification suite
- **Before `/gsd:verify-work`:** Full suite + clean redeploy must pass
- **Max feedback latency:** 2 seconds (doc checks), 60 min (redeploy)

---

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Test Type | Automated Command | Status |
|---------|------|------|-------------|-----------|-------------------|--------|
| 07-01-01 | 01 | 1 | DOC-01, DOC-03 | grep | `grep -c "^127.0.0.1" README.md` + `grep -q "docker compose -f linshare_app" README.md` | pending |
| 07-01-02 | 01 | 1 | DOC-02 | grep | `grep -q "## Troubleshooting" README.md` + 6 topic checks | pending |
| 07-01-03 | 01 | 1 | INFRA-01 | file+grep | `test -f AUDIT-REPORT.md` + `grep -q "docker exec -i" AUDIT-REPORT.md` | pending |
| 07-02-01 | 02 | 2 | INFRA-02 | docker | `docker ps --filter status=restarting \| wc -l` + container count >= 30 | pending |
| 07-02-02 | 02 | 2 | DOC-01 | human | Browser verification of all URLs | pending |

---

## Wave 0 Requirements

- Existing infrastructure covers all phase requirements (documentation + manual validation).

---

## Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| README followable from scratch | DOC-01, INFRA-02 | Requires full deployment run | Clean redeploy following only README |
| All service URLs accessible | INFRA-02 | Browser rendering | Open each URL after redeploy |
| Troubleshooting entries are helpful | DOC-02 | Subjective quality | Read section as newcomer |
| AUDIT-REPORT.md is comprehensive | INFRA-01 | Completeness judgment | Review all categories |

---

## Validation Sign-Off

- [ ] All tasks have automated verify or Wave 0 dependencies
- [ ] Sampling continuity: no 3 consecutive tasks without automated verify
- [ ] Wave 0 covers all MISSING references
- [ ] No watch-mode flags
- [ ] Feedback latency < 2s (doc checks)
- [ ] `nyquist_compliant: true` set in frontmatter

**Approval:** pending
