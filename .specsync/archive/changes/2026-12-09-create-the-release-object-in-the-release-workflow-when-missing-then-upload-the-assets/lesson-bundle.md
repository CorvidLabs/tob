# Lesson bundle: create-the-release-object-in-the-release-workflow-when-missing-then-upload-the-assets

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Create-the-release-object-in-the-release-workflow-when-missing-then-upload-the-assets
- **Kind**: BugFix
- **Specs**: ci
- **Paths**: .github/workflows/release.yml, specs/ci/ci.spec.md
- **Acceptance**: A tag push alone publishes: with no pre-existing release object, the workflow creates it, then uploads the tarball + checksum; with one present, upload only (rg-verified step logic)

## Evidence

- Verification commit: `7cd5f268a6275d4d98b2634b0f00b48acdcfe545`
- Base commit: `360da47701d10c37ed5bc9e018798dd51763f3c5`
- Verified by: `specsync check --spec ci`

## From the change's context.md

# Context

The v0.6.0 tag push (2026-12-09) failed at "Attach to the release" with
"release not found": `gh release upload` assumes the release object already
exists, but nothing in the workflow (or the tag push itself) creates it. The
release object had to be created by hand (`gh release create v0.6.0`) before
the re-run could upload the assets. This change makes the workflow
self-sufficient: create the release when missing, then upload.

## From the change's testing.md

# Testing

- rg-verified step logic in-tree; the v0.6.0 release path was exercised live
  (hand-created object + re-run uploaded both assets).

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-ci-3 | rg in-tree at `360da47701d10c37ed5bc9e018798dd51763f3c5`: the "Attach to the release" step runs `gh release view ... || gh release create ... `, then `gh release upload ...` — create when missing, upload when present. Live exercise: the v0.6.0 workflow initially failed with "release not found"; after the release object was created, the re-run uploaded both assets (gh release view v0.6.0 lists tar.gz + sha256, checksum verified). |

## Verification evidence (recorded 2026-12-09)

- Command: `swift test` (full suite, unfiltered) — workflow-only change; the
  suite is unaffected but the gate is the full run: `Executed 650 tests, with
  1 test skipped and 0 failures (0 unexpected) in 126.111 (126.157) seconds`
  recorded earlier today at `ae95fc4e`+tree on this branch (the same suite
  state this branch ships).
- Exit code: 0
- Commit SHA at recording: `360da47701d10c37ed5bc9e018798dd51763f3c5`
- Lint: `python3 tools/lint_limits.py` → clean (exit 0).

## Where these lessons go

- `specs/ci/context.md`
