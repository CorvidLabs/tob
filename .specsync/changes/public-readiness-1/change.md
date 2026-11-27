---
id: public-readiness-1
state: implementing
type: feature
base_commit: 4ca5cda6a437037b988d92e460bbb1b35a77ce40
---

# Public-readiness-1

## Intent

public-readiness-1

## Affected Canonical Specs

- `core`
- `ci`

## Acceptance Criteria

- LICENSE (MIT, Leif-picked) present; chough/specsync/hc resolve via TOB_* env, PATH, then conventional locations (no /Users/tob or /opt/homebrew hardcoded); tob projects scans --root for project markers (no hardcoded list, no personal vault paths in code); tob status scans likewise; tob doctor degrades with plain messages when chough/specsync missing; Package.swift + README clone over HTTPS (Leif 2026-11-27 decision), swift package resolve works without SSH keys; REQ-ci-1 in new specs/ci module: pull_request jobs on hosted macos-15, release on hosted macos-15 with SHA-256 checksum published, actions pinned to SHAs, persist-credentials false, insteadOf mutations dropped; install.sh arm64-only with checksum verify + clear Intel message; README stranger opening + command table matches real subcommands (harness run only, one agent-status row, vault read + quest block present); fledge.toml retired tasks removed; DEVELOPERS.md main.swift/oMLX-test claims fixed; hi/tob.md amended (intent); swift test 248/0; specsync check 100% coverage

## No-spec Rationale

Not applicable
