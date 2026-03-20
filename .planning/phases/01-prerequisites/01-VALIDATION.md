---
phase: 1
slug: prerequisites
status: draft
nyquist_compliant: false
wave_0_complete: false
created: 2026-03-20
---

# Phase 1 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | Shell commands (grep, test, ping) — documentation phase, no code tests |
| **Config file** | none |
| **Quick run command** | `grep -c '## Prerequisites' README.md` |
| **Full suite command** | `test -f .env.example && grep -q 'BASE_DOMAIN' .env.example && grep -q 'twake.local' /etc/hosts` |
| **Estimated runtime** | ~1 second |

---

## Sampling Rate

- **After every task commit:** Run quick grep checks on modified files
- **After every plan wave:** Verify all PREREQ-XX criteria
- **Before `/gsd:verify-work`:** Full checklist must pass
- **Max feedback latency:** 1 second

---

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|-----------|-------------------|-------------|--------|
| 01-01-01 | 01 | 1 | PREREQ-01 | grep | `grep -q '## Prerequisites' README.md` | n/a | pending |
| 01-01-02 | 01 | 1 | PREREQ-02 | file+grep | `test -f .env.example && grep -q 'BASE_DOMAIN' .env.example` | n/a | pending |
| 01-01-03 | 01 | 1 | PREREQ-03 | grep | `grep -q '/etc/hosts' README.md && grep -q 'twake.local' README.md` | n/a | pending |
| 01-01-04 | 01 | 1 | PREREQ-04 | grep | `grep -q 'docker-registry.linagora.com' README.md` | n/a | pending |

*Status: pending · green · red · flaky*

---

## Wave 0 Requirements

- Existing infrastructure covers all phase requirements (documentation-only phase — no test framework needed).

---

## Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| /etc/hosts entries resolve | PREREQ-03 | Requires OS-level DNS | Run `ping -c1 twake.local` after applying hosts entries |
| sudo docker works | PREREQ-01 | Requires user permissions | Run `sudo docker info` and verify no error |
| README is readable by newcomer | All | Subjective quality | Read README Prerequisites section as a newcomer |

---

## Validation Sign-Off

- [ ] All tasks have automated verify or Wave 0 dependencies
- [ ] Sampling continuity: no 3 consecutive tasks without automated verify
- [ ] Wave 0 covers all MISSING references
- [ ] No watch-mode flags
- [ ] Feedback latency < 1s
- [ ] `nyquist_compliant: true` set in frontmatter

**Approval:** pending
