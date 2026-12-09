---
change: fix-the-vault-case-cargo-adapter-bindings-bug-2026-11-25-switch-the-tc-vault-case-bindings-from-the-cargo-test-adapter
artifact: plan
---

# Plan

## Approach

Rewrite each `TC-vault-*` binding in `.chough/cases/vault.cases.toml` from
`adapter = "cargo-test"` to `adapter = "command"` with
`command = ["swift", "test", "--filter", "<the case's test>"]` and an
`expect_output` fragment naming the test (e.g. `Test Suite '<Test>' passed`).
Then run `chough cases run` for at least one vault case and record the passed
observation on the bug.

## Out of scope

- Any chough or spec-sync code change (the command adapter already works).
- Changing what the vault tests themselves assert.

## Steps

1. Rewrite the bindings in `.chough/cases/vault.cases.toml`.
2. `chough cases list` — bindings parse.
3. `chough cases run <one vault case>` — real passed observation.
4. Record the observation on the bug; drive the change to ship.

## Risks

- A test name drifts from its binding; the expect_output fragment then never
  matches. Mitigation: copy names from the test functions, not from memory.

## Constraints consulted

- tob TOB-6 (one command per job) and the Swift-first decision (Leif,
  2026-11-21): vault tests are Swift, so the adapter must invoke swift test.
- EvidenceLedger discipline (tob TobKit): observations are recorded with real
  evidence, never claimed.
