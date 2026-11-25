---
change: vault-index-title-fallback-drops-the-md-extension-not-one-character
artifact: tasks
---

# Tasks

- [x] T1 Fix the `.md` suffix drop in `Vault.title(ofFile:)`
- [x] T2 New fallback test in `Tests/TobKitTests/VaultTests.swift` (real temp file, real function)
- [x] T3 `swift build && swift test` green, plus the repository checks
- [x] T4 Real-path check: built binary + scratch vault + untitled note (testing.md)
- [x] T5 `docs/VAULT.md` index bullet + changelog entry under `changelog.d/`

Plain text, not checkboxes (they would block `change check`):

- Human gate: "Scope approval of this change" must be recorded before T1.
- Chough cases: run or record the vault index case in the session's test
  stage, after implementation.
