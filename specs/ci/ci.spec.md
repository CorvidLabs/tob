---
module: ci
version: 1
status: active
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
repository: stranger-authored code never executes on a self-hosted runner,
and release artifacts are verifiable by a stranger. The installer SHALL
download and unpack release assets into a private temporary directory
created with `mktemp -d` and removed by a trap on exit; it SHALL NOT write to
a fixed path under `/tmp` that another local user could predict or pre-empt.
The ci.yml header comment names both REQ-ci-1 phases (pre-switch:
pull_request jobs MAY run self-hosted; post-switch: ephemeral hosted runners,
flip in the same change as the visibility switch) instead of asserting the
post-switch phase alone in the present tense.

## Public API

The ci module's exported surface is its three GitHub Actions workflow files,
keyed by YAML path. Each is a contract point REQ-ci-1 governs.

| Export | File | Meaning |
|--------|------|---------|
| `name` | `.github/workflows/ci.yml` | Workflow display name. |
| `on` | `.github/workflows/ci.yml` | Triggers: pull_request and push to main. |
| `concurrency` | `.github/workflows/ci.yml` | Cancels superseded runs per ref. |
| `jobs` | `.github/workflows/ci.yml` | Job collection. |
| `jobs.build` | `.github/workflows/ci.yml` | Build/test job. |
| `jobs.archive` | `.github/workflows/ci.yml` | Chough archive job. |
| `jobs.guard` | `.github/workflows/ci.yml` | Runner-policy guard: while the repo is private, fails unless `release.yml` names the self-hosted runner; while public, fails when any workflow names a self-hosted `runs-on` (REQ-ci-1). |
| `jobs.release` | `.github/workflows/release.yml` | Tag-triggered release build + checksum upload. |
| `permissions.contents` | `.github/workflows/release.yml` | Job-level contents write for asset upload only (the release job's own block). |
| `permissions` | `.github/workflows/chough-labels.yml` | Top-level least-privilege workflow permissions. |
| `permissions.pull-requests` | `.github/workflows/chough-labels.yml` | Labeler PR write. |
| `jobs.label` | `.github/workflows/chough-labels.yml` | Chough label application job. |

## Invariants

- Pre-switch (private repo): a `pull_request`-triggered job MAY run
  self-hosted. Post-switch (public, tob#52): a `pull_request`-triggered job
  always selects an ephemeral GitHub-hosted runner. In-file guards are not
  enforcement: a fork PR supplies its own workflow file (runs-on included).
- Third-party actions are pinned to full commit SHAs; checkouts drop
  persisted credentials.

## Behavioral Examples

- A reader of specs/ci/requirements.md finds exactly one REQ-ci-1 — the
  two-phase contract. Any second REQ heading for the same id is a defect (a
  paraphrase once materialized as an append, leaving two contradictory
  definitions; caught by Astra r8 F0).
- REQ-ci-2's lint gate fails a PR that adds an 801-line file outside the
  allowlist, while the five allowlisted breaches report as warnings; a pinned
  file that grows past its pin fails even though it is allowlisted.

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
| 2026-12-04 | REQ-ci-2 added: size/complexity lint gate with the five known breaches allowlisted (PR #75). |
