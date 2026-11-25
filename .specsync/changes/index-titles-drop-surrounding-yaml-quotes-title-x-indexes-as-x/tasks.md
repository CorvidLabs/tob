---
change: index-titles-drop-surrounding-yaml-quotes-title-x-indexes-as-x
artifact: tasks
---

# Tasks

- [ ] T1 One-pair quote stripping in `frontMatterTitle` (double or single, matching only)
- [ ] T2 Tests in `Tests/TobKitTests/VaultTests.swift`: double-quoted, single-quoted, unquoted, unbalanced
- [ ] T3 `swift build && swift test` green, plus the repository checks
- [ ] T4 Real-path check: built binary + scratch vault + `title: "X"` note (testing.md)
- [ ] T5 `docs/VAULT.md` index bullet (after the q-4-2 edit) + changelog entry under `changelog.d/`

Plain text, not checkboxes (they would block `change check`):

- Human gate: "Scope approval of this change" must be recorded before T1.
- Ordering: the q-4-2 change
  (vault-index-title-fallback-drops-the-md-extension-not-one-character)
  is approved and materialized before this one's delta applies.
- Chough cases: run or record the vault index case in the session's
  test stage, after implementation.
