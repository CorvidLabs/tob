# Tasks

- [ ] T1 `Vault.indexEntries`: skip entries with `isSymbolicLinkKey == true` or `isRegularFileKey == false` (resourceValues; a missing value counts as not regular)
- [ ] T2 Planted-escaping-symlink test in `Tests/TobKitTests/VaultTests.swift`: `agents/inbox/x.md -> ../../people/leif/n.md` is not listed and its target's title never reaches the rebuilt `agents/index.md`; regular notes still listed
- [ ] T3 `TobKit.readVaultNote`: factor resolve-and-contain into a helper; re-resolve and re-check the prefix immediately before opening (TOCTOU re-check); doc comment updated
- [ ] T4 Unit-level tests in `Tests/TobKitTests/TobFailuresTests.swift`: the helper directly (escaping symlink → refused, regular note → inside path, dangling escaping symlink → own path, symlinked parent escaping → refused); readVaultNote: dangling escaping symlink reports `.missing`, and once the outside target exists the read is `.refused`, never `.contents`
- [ ] T5 `docs/VAULT.md`: short "Boundary" note — path-level policy gate on a single-user Mac; symlinks caught (read + index), hardlinks pass by design, check-then-open not atomic; symlinked notes are not indexed
- [ ] T6 Trailing newline in `Tests/TobKitTests/TobFailuresTests.swift`; `changelog.d/` entry; `swift build` + full `swift test` green after every code edit

Plain text, not checkboxes that would block `change check`:

- Human gate: "Scope approval of this change" must be recorded before T1.
- Branch: work only on `vault-boundary-fixes`; PR after the
  implementation review passes (PR-only rule).
- Chough cases: the TC-vault-* case runs record not-run through the
  cargo-test adapter (open bug from the q-4 round); the bound Swift
  tests are run directly in the test stage.
