---
change: "grok-external-audit-fixes-1-release-yml-on-party-harness-driving-is-self-hosted-from-merge-941bf1ab-a-security"
date: 2026-12-09
---

Grok external-audit fixes: (1) release.yml on party-harness-driving is self-hosted from merge 941bf1ab — a security regression; restore macos-15; (2) add a hosted-runner CI guard that fails if release.yml is not macos-15 or if the repo is public and any workflow says self-hosted; (3) daemon rune socket hardening — serve() continues when getpeereid fails and chmod(0600) result is ignored; real second-process persistence test; (4) approval binding — a quote binds to one change digest, scope words cannot close review, raw swift test summary+SHA+exit stored with the change; (5) one-writer-per-checkout — launcher refuses a cwd held by another live agent
