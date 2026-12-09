---
change: fix-the-vault-case-cargo-adapter-bindings-bug-2026-11-25-switch-the-tc-vault-case-bindings-from-the-cargo-test-adapter
artifact: context
---

# Context

The vault case bindings in `.chough/cases/vault.cases.toml` declare
`adapter = "cargo-test"` with `test_target = "VaultTests"`. tob is a Swift
package, not a Cargo project: chough's `argv_for` shells out to
`cargo test --locked`, which cannot run here, so every vault case run fails
before a test executes. Noticed 2026-11-25 when the first real
`chough cases run` against the vault cases failed with a cargo error; the
binding predates the Swift-first decision (Leif, 2026-11-21).

Constraints: chough's `command` adapter runs an arbitrary argv and matches
`expect_output` fragments — that is the supported shape. The bug is recorded
as `2026-11-25-switch-the-tc-vault-case-bindings-from-the-cargo-test-adapter`.
Nothing else references the cargo-test adapter in this repo.
