---
change: release-0-4-1-version-pins-agree
---
# Testing

- swift test: 412 tests, 0 failures.
- `rg -n '0\.4\.0' --glob '!CHANGELOG.md' --glob '!**/history/**' --glob
  '!agents/**' --glob '!herdr-templates/**'` returns no version pins.
- `tob --version` prints 0.4.1; `tob env` prints `TobKit v0.4.1`.

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-core-1 | `swift test --filter testCLIVersionLiteral` 0 failures — the pin and the failure messages say 0.4.1; the subcommand list and shared-constant rule preserved verbatim. |
| REQ-package-5 | TobKit.version = 0.4.1 (the shared constant REQ-package-5 names); `tob env` prints `TobKit v0.4.1`; the testing checklist expects 0.4.1. |
