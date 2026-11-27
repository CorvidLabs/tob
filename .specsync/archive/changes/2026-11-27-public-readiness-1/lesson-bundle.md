# Lesson bundle: public-readiness-1

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Public-readiness-1
- **Kind**: Feature
- **Specs**: core, ci
- **Paths**: Sources/TobKit/TobKit.swift, Sources/tob/Tob.swift, Package.swift, README.md, docs/DEVELOPERS.md, fledge.toml, scripts/install.sh, .github/workflows/ci.yml, .github/workflows/release.yml, .github/workflows/chough-labels.yml, specs/ci/, hi/tob.md, LICENSE
- **Acceptance**: LICENSE (MIT, Leif-picked) present; chough/specsync/hc resolve via TOB_* env, PATH, then conventional locations (no /Users/tob or /opt/homebrew hardcoded); tob projects scans --root for project markers (no hardcoded list, no personal vault paths in code); tob status scans likewise; tob doctor degrades with plain messages when chough/specsync missing; Package.swift + README clone over HTTPS (Leif 2026-11-27 decision), swift package resolve works without SSH keys; REQ-ci-1 in new specs/ci module: pull_request jobs on hosted macos-15, release on hosted macos-15 with SHA-256 checksum published, actions pinned to SHAs, persist-credentials false, insteadOf mutations dropped; install.sh arm64-only with checksum verify + clear Intel message; README stranger opening + command table matches real subcommands (harness run only, one agent-status row, vault read + quest block present); fledge.toml retired tasks removed; DEVELOPERS.md main.swift/oMLX-test claims fixed; hi/tob.md amended (intent); swift test 248/0; specsync check 100% coverage

## Evidence

- Verification commit: `32cac5501b29310247226131abdf4c8a2891b3c7`
- Base commit: `4ca5cda6a437037b988d92e460bbb1b35a77ce40`
- Verified by: `specsync check --spec ci --spec core --spec package`

## From the change's context.md

# Context

An outside review of main (2026-11-27) found the engineering solid but the repo
not ready for strangers. Leif adopted the handoff. This change carries the
code+docs+CI fixes that do NOT need another human decision: license (Leif chose
MIT), HTTPS deps (Leif chose the public-repo exception), portable binary
resolution, project scanning, REQ-ci-1 + workflow hardening (advisor-reviewed by
Astra and Fable), installer checksums, doc drift, README stranger opening
(intent amendment approved). The visibility switch itself is Leif's alone.

Advisor review trail: /tmp/reviews/public-ci-astra.md (Astra, block → all
findings addressed), /tmp/reviews/public-ci-fable.md (Fable, pass; corrections
adopted: fork-PR-supplies-own-workflow enforcement note, SHA pins,
persist-credentials, --clobber dropped, REQ-ci-1 text).

## From the change's design.md

# Design
Design decisions live in the advisor reports (public-ci-astra.md,
public-ci-fable.md) and REQ-ci-1's rationale: runner-label split is the
enforcement, in-file guards are not (fork PRs supply their own workflow file).

## From the change's testing.md

# Testing
- swift test: 248/0 (run locally)
- specsync check: 9 specs, 100% file+LOC coverage
- Real-path: TOB_CHOUGH=/nonexistent → plain "chough unavailable" message;
  tob projects --root /tmp/pubready-demo discovers a marker project;
  swift package resolve from clean (no SSH keys involved) over HTTPS
- YAML parse: all three workflows

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-core-10 | swift test 248/0 (resolver + scan covered by TobCommandTests); real-path: `TOB_CHOUGH=/nonexistent/chough tob doctor` prints the resolved override path in the unavailability message; `tob projects --root /tmp/pubready-demo` discovers the marker project; no /Users/tob or /opt/homebrew literal remains in TobKit path values (rg verified) |
| REQ-ci-1 | workflow YAMLs parse; rg confirms no pull_request_target/workflow_run; all `runs-on` for pull_request jobs are `macos-15` (hosted), release job hosted; every checkout/action pinned to 11bd71901bbe5b1630ceea73d27597364c9af683 (v4.2.2) or CorvidLabs/spec-sync@3d57fa1 with persist-credentials: false; release.yml publishes ${asset}.sha256; install.sh verifies checksum, refuses Intel (bash -n syntax-checked); advisor reviews: /tmp/reviews/public-ci-astra.md (block→addressed), /tmp/reviews/public-ci-fable.md (pass) |

## Where these lessons go

- `specs/core/context.md`
- `specs/ci/context.md`
