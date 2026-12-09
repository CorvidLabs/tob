---
change: create-the-release-object-in-the-release-workflow-when-missing-then-upload-the-assets
artifact: testing
---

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
