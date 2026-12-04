---
change: size-and-complexity-lint-gate-fail-ci-on-file-ceilings-past-800-lines-or-cyclomatic-complexity-past-15-with-the-five
artifact: tasks
---

# Tasks

- [x] Add KNOWN_BREACHES allowlist to tools/lint_limits.py (file:lines), fail
      on any breach not listed; warn on entries that shrank under the ceiling.
- [x] Run the tool locally: exit 0 with the allowlist; exit 1 on a synthetic
      breach (Sources/tob/LintSyntheticBreach.swift, removed after); exit 1 on a
      grown-past-pin; removable-entry warning printed. (2026-12-04)
- [ ] Push to PR #75; CI green (Archive, build incl. lint, label).
