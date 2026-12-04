---
change: size-and-complexity-lint-gate-fail-ci-on-file-ceilings-past-800-lines-or-cyclomatic-complexity-past-15-with-the-five
artifact: testing
---

# Testing

- Local: `python3 tools/lint_limits.py` exits 0 with the allowlist; a
  synthetic 801-line file fails it (exit 1); an allowlisted entry shrunk under
  800 prints the removable-entry warning.
- CI: the lint step in .github/workflows/ci.yml on PR #75 goes green; the full
  test suite stays 484/0.
