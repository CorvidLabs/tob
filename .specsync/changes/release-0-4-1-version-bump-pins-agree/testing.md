---
change: release-0-4-1-version-bump-pins-agree
---
# Testing

- swift test: 412 tests, 0 failures (run at the bump commit).
- `rg -n '0\.4\.0' --glob '!CHANGELOG.md' --glob '!**/history/**' --glob
  '!agents/**' --glob '!herdr-templates/**'` returns no version pins (the
  changelog's historical section and history/ archives keep theirs).
- `tob --version` prints 0.4.1 (the CLI pin test asserts it).

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-core-1 | `swift test --filter testCLIVersionLiteral` 0 failures — the pin and the failure messages say 0.4.1; `tob --version` prints 0.4.1 (commit in this change). |
| REQ-package-5 | `tob env` prints `TobKit v0.4.1` (TobKit.version = 0.4.1, same constant the CLI pin asserts); specs/package testing checklist updated to expect 0.4.1. |
