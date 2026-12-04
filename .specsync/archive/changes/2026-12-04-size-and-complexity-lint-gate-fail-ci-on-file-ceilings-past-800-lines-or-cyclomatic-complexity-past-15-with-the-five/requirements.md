---
change: size-and-complexity-lint-gate-fail-ci-on-file-ceilings-past-800-lines-or-cyclomatic-complexity-past-15-with-the-five
artifact: requirements
---

# Requirements

- REQ-ci-2 (added): CI lints size/complexity on every push and PR — files past
  800 lines or functions past cyclomatic 15 fail; the five known breaches are
  allowlisted by name and line count until the split batch removes them.
