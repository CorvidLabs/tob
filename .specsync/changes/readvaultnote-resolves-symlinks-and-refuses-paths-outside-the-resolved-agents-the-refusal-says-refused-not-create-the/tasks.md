---
change: readvaultnote-resolves-symlinks-and-refuses-paths-outside-the-resolved-agents-the-refusal-says-refused-not-create-the
artifact: tasks
---

# Tasks

- [x] T1 Typed read result (contents / missing / refused) + symlink containment in `readVaultNote`
- [x] T2 Vault read handler: refusal message vs missing-note next action
- [x] T3 Adapt the three existing read tests to the new result (same inputs)
- [x] T4 New symlink-escape refusal tests (escaping note, symlinked parent folder)
- [x] T5 `swift build && swift test` green, plus the repository checks
- [x] T6 Real-path check: built binary + scratch vault + escaping symlink (testing.md)
- [x] T7 `docs/VAULT.md` code-enforcement paragraph + changelog entry under `changelog.d/`

Plain text, not checkboxes (they would block `change check`):

- Human gate: "Scope approval of this change" must be recorded before T1.
- Chough cases: run or record the vault read refusal case in the session's
  test stage, after implementation.
