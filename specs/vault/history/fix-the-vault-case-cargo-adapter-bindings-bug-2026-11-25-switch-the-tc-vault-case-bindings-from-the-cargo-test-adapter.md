---
change: "fix-the-vault-case-cargo-adapter-bindings-bug-2026-11-25-switch-the-tc-vault-case-bindings-from-the-cargo-test-adapter"
date: 2026-12-08
---

Fix the vault-case cargo-adapter bindings (bug 2026-11-25): switch the TC-vault-* case bindings from the cargo-test adapter, which always records not-run in this Swift package, to the command adapter running swift test --filter with expect_output fragments; verify a real passed observation and record it on the bug
