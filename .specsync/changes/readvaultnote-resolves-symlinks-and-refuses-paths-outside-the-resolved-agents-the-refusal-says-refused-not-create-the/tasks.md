---
change: readvaultnote-resolves-symlinks-and-refuses-paths-outside-the-resolved-agents-the-refusal-says-refused-not-create-the
artifact: tasks
---

# Tasks

- [ ] T1 Typed read result (contents / missing / refused) + symlink containment in `readVaultNote`
- [ ] T2 Vault read handler: refusal message vs missing-note next action
- [ ] T3 Adapt the three existing read tests to the new result (same inputs)
- [ ] T4 New symlink-escape refusal tests (escaping note, symlinked parent folder)
- [ ] T5 `swift build && swift test` green, plus the repository checks
- [ ] T6 Real-path check: built binary + scratch vault + escaping symlink (testing.md)
- [ ] T7 `docs/VAULT.md` code-enforcement paragraph + changelog entry under `changelog.d/`

Plain text, not checkboxes (they would block `change check`):

- Human gate: "Scope approval of this change" must be recorded before T1.
- Chough cases: run or record the vault read refusal case in the session's
  test stage, after implementation.
