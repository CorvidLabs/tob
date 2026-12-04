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
- Observed: local lint exit 0 with the allowlist; synthetic breach exit 1
  (LintSyntheticBreach.swift, removed after); grown-past-pin exit 1;
  removable-entry warning. Local swift test 484/0 (2026-12-04). Post-archive
  runner runs: 47369241585 (lint failed on the un-allowlisted breaches — the
  gate working), 47370941229 (Archive refusing the open change by design;
  build gated behind it). The green Archive+build+lint run after this archive
  is the closing evidence.

## Requirement evidence

| Requirement | Evidence |
|-------------|----------|
| REQ-ci-2 | tools/lint_limits.py allowlist (048f88d): local run exit 0 with five allowlisted warnings; synthetic 801-line Sources/tob/LintSyntheticBreach.swift → exit 1 (file removed after); grown-past-pin (pin lowered to 10 in a temp copy) → exit 1; shrunk-entry warning path printed the removable-entry line. Local swift test 484/0 twice (2026-12-04). Runner runs 47369241585 (lint failed on the un-allowlisted five — the gate working) and 47370941229 (Archive refusing the open change; build gated behind archive). The post-archive Archive+build+lint green run is the closing evidence. |
