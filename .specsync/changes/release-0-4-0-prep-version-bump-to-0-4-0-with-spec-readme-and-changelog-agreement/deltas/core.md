---
change: release-0-4-0-prep-version-bump-to-0-4-0-with-spec-readme-and-changelog-agreement
module: core
---

# Deltas — core

## Modified

### REQUIREMENT REQ-core-1

Version literal updated from `0.3.1` to `0.4.0` (release 0.4.0 carries XP
sources 1–4 (#59), agent-safety-2 (#60), the live end-to-end suite (#61) and
usage XP source 5 (#62) — four feature changes, so a minor bump). The single
shared constant `TobKit.version` stays the only home of the literal; the
pinning test is renamed to a version-free name
(`testCLIVersionLiteralAndTobKitVersionMatchThePinnedRelease`) so it cannot
drift again, and the 0.3.1-era docstrings keep their original dates.

Acceptance Criteria:
- `tob --version` prints `0.4.0`.
- `Tob.configuration.version`, `TobKit().version`, and `TobKit.version`
  are equal in a test, and the current value is pinned to `0.4.0`.
- The renamed test keeps the equality pin; the 0.3.1 history docstrings are
  unchanged.
