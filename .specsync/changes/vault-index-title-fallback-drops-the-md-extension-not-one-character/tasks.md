---
change: vault-index-title-fallback-drops-the-md-extension-not-one-character
artifact: tasks
---

# Tasks

- [ ] T1 Fix the `.md` suffix drop in `Vault.title(ofFile:)`
- [ ] T2 New fallback test in `Tests/TobKitTests/VaultTests.swift` (real temp file, real function)
- [ ] T3 `swift build && swift test` green, plus the repository checks
- [ ] T4 Real-path check: built binary + scratch vault + untitled note (testing.md)
- [ ] T5 `docs/VAULT.md` index bullet + changelog entry under `changelog.d/`

Plain text, not checkboxes (they would block `change check`):

- Human gate: "Scope approval of this change" must be recorded before T1.
- Chough cases: run or record the vault index case in the session's test
  stage, after implementation.
