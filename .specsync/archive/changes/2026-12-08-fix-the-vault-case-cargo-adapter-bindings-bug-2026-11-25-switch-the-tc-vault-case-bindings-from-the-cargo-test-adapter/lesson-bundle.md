# Lesson bundle: fix-the-vault-case-cargo-adapter-bindings-bug-2026-11-25-switch-the-tc-vault-case-bindings-from-the-cargo-test-adapter

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Fix the vault-case cargo-adapter bindings (bug 2026-11-25): switch the TC-vault-* case bindings from the cargo-test adapter, which always records not-run in this Swift package, to the command adapter running swift test --filter with expect_output fragments; verify a real passed observation and record it on the bug
- **Kind**: Feature
- **Specs**: vault
- **Paths**: .chough/cases/vault.cases.toml, .chough/cases/, .specsync/rebaseline-ledger.jsonl, specs/vault/
- **Acceptance**: Each TC-vault-* case binding in .chough/cases/vault.cases.toml runs its swift test via the command adapter (swift test --filter <test>) and a real chough cases run records a passed observation on at least one vault case; no binding references the cargo-test adapter afterward

## Evidence

- Verification commit: `6b3a07de99bd3e596d7c05483f885d0c04151d6b`
- Base commit: `769ead451250a25e087e52f88bc716de388fa7fa`
- Verified by: `specsync check --spec vault`

## From the change's context.md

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

## From the change's testing.md

# Testing

## Verification

1. `chough cases list` — bindings parse, adapters are `command`.
2. `chough cases run <vault case>` — exit 0, passed observation recorded.
3. `grep -c 'cargo-test' .chough/cases/vault.cases.toml` — 0.

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-vault-15 | chough cases run: all 8 TC-vault-* cases passed at revision c62267c (observations 2026-12-08-tc-vault-* in the session evidence folder); grep -c cargo-test on the bindings file returns 0 |

## Gate

Leif's approval of the change definition, recorded through the lifecycle.

## Where these lessons go

- `specs/vault/context.md`
