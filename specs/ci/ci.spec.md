---
module: ci
version: 1
status: draft
files:
  - .github/workflows/ci.yml
  - .github/workflows/release.yml
  - .github/workflows/chough-labels.yml
  - scripts/install.sh
db_tables: []
depends_on: []
---

# CI

The repository's GitHub Actions workflows and the release installer: what runs
where, on whose code, and what a release asset must carry.

## Purpose

Make continuous integration and release publishing safe for a public
repository: stranger-authored code never executes on a self-hosted runner, and
release artifacts are verifiable by a stranger.

## Public API

Not applicable — workflows and installer scripts, no Swift API.

## Invariants

- A `pull_request`-triggered job always selects an ephemeral GitHub-hosted
  runner. In-file guards are not enforcement: a fork PR supplies its own
  workflow file (runs-on included).
- Third-party actions are pinned to full commit SHAs; checkouts drop
  persisted credentials.

## Behavioral Examples

- A fork PR touching `Sources/` runs `archive` + `build` on `macos-15`; the
  self-hosted runner is never scheduled for the event.
- A `v*` tag push runs the release job on `macos-15` and uploads
  `tob-aarch64-apple-darwin.tar.gz` plus its `.sha256`.
- A reader of specs/ci/requirements.md finds exactly one REQ-ci-1 — the
  two-phase contract. Any second REQ heading for the same id is a defect (a
  paraphrase once materialized as an append, leaving two contradictory
  definitions; caught by Astra r8 F0).

## Error Cases

- A fork PR that rewrites its workflow file to request `[self-hosted, macOS]`
  still lands on a hosted runner only if GitHub honors the PR's file — which is
  exactly why the repo setting "Require approval for all external contributors"
  is the day-one gate; the workflow split limits blast radius, the approval
  setting stops first contact.
- An Intel Mac running `scripts/install.sh` exits 1 with a build-from-source
  instruction, never a silent wrong-arch download.

## Dependencies

### Consumes

| Module | What is used |
|--------|-------------|
| (none) | Workflows shell out to `swift`, `gh`, `shasum`. |

## Change Log

| Date | Change |
|------|--------|
| 2026-11-27 | Module created for the public-readiness work (REQ-ci-1). |
