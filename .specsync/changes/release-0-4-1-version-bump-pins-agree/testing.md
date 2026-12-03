---
change: release-0-4-1-version-bump-pins-agree
---
# Testing

- swift test: 412 tests, 0 failures (run at the bump commit).
- `rg -n '0\.4\.0' --glob '!CHANGELOG.md' --glob '!**/history/**' --glob
  '!agents/**' --glob '!herdr-templates/**'` returns no version pins (the
  changelog's historical section and history/ archives keep theirs).
- `tob --version` prints 0.4.1 (the CLI pin test asserts it).
