---
id: grok-external-audit-fixes-1-release-yml-on-party-harness-driving-is-self-hosted-from-merge-941bf1ab-a-security
state: verifying
type: operations
base_commit: 8e1d1e1024668c28ce87b971cbc27b0a061f40be
---

# Grok external-audit fixes: (1) release.yml on party-harness-driving is self-hosted from merge 941bf1ab — a security regression; restore macos-15; (2) add a hosted-runner CI guard that fails if release.yml is not macos-15 or if the repo is public and any workflow says self-hosted; (3) daemon rune socket hardening — serve() continues when getpeereid fails and chmod(0600) result is ignored; real second-process persistence test; (4) approval binding — a quote binds to one change digest, scope words cannot close review, raw swift test summary+SHA+exit stored with the change; (5) one-writer-per-checkout — launcher refuses a cwd held by another live agent

## Intent

Grok external-audit fixes: (1) release.yml on party-harness-driving is self-hosted from merge 941bf1ab — a security regression; restore macos-15; (2) add a hosted-runner CI guard that fails if release.yml is not macos-15 or if the repo is public and any workflow says self-hosted; (3) daemon rune socket hardening — serve() continues when getpeereid fails and chmod(0600) result is ignored; real second-process persistence test; (4) approval binding — a quote binds to one change digest, scope words cannot close review, raw swift test summary+SHA+exit stored with the change; (5) one-writer-per-checkout — launcher refuses a cwd held by another live agent

## Affected Canonical Specs

- `core`
- `ci`

## Acceptance Criteria

- 1) release.yml selects macos-15 on this branch and main (rg verified) and the workflow comment matches. 2) A new hosted-runner CI guard job fails when release.yml deviates from macos-15 or when the repository is public while any workflow names self-hosted (pinned by a test or explicit rg check in the workflow). 3) DaemonRune.serve closes the connection when getpeereid fails; chmod failure is thrown, not ignored; a second-process persistence test exists (spawn in one process, status/read in another). 4) The approval-binding rules are recorded as requirements in the change that lands them (specsync/chough layer) — quote binds one digest, scope-words cannot close review, swift test summary+SHA+exit stored in verification. 5) tob harness run refuses a cwd whose git directory is held by another live agent (one-writer rule), with a test. 6) Full swift test suite green; lint clean; real tob.toml md5 unchanged.

## No-spec Rationale

Not applicable
