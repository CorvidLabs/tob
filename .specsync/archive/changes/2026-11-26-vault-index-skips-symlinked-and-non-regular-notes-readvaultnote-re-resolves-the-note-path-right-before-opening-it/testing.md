# Testing

Unit tests (real temp vault roots, real functions):

1. New — planted escaping symlink in the index (T2):
   `agents/inbox/x.md -> ../../people/leif/n.md` with a real `people/`
   note outside `agents/`; `indexEntries` skips it, the rebuilt
   `index.md` never contains the outside title, and a regular note in
   the same folder is still listed. Red before the fix: the outside
   title appears in the index.
2. New — the resolve-and-contain helper (T4, the re-check logic
   directly): escaping symlink with target → `nil` (refused); regular
   note → resolved path inside `agents/`; dangling escaping symlink →
   its own in-vault path; symlinked parent folder escaping → `nil`.
3. New — readVaultNote across the window (T4): dangling escaping
   symlink → `.missing` (documented semantics, unchanged); create the
   outside target → the next read is `.refused`, never `.contents`.
4. Existing — all q-4 read tests (present, missing, `people` path,
   symlink escapes, dangling) and the q-4 index tests stay green, same
   inputs, same behaviour.

Real path (TOB-9): after the build, set the vault-root environment
override to a scratch vault, plant `agents/inbox/x.md` →
`../../people/leif/n.md` with a titled people note, run the built CLI's
`vault index`, and observe the outside title absent from the written
`agents/index.md` while the regular notes are listed; run the built
CLI's `vault read` on the planted path and observe the refusal line
(exit 1, no contents).

Repository checks: `swift build && swift test` stays green after every
code edit. This repository's fledge config has no `fmt` or `lint` task
(`error: Unknown task`), so the suite is the check.

The TC-vault-* Chough cases (TC-vault-index bound to
`testSyncRebuildsIndexAndCommitsNewNote`) run or record in the test
stage; they currently record `not-run` through the cargo-test adapter
(open bug from the q-4 round), and their bound Swift tests are run
directly.

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-vault-12 (modified) | planted-escaping-symlink index test (red before: outside title in index; green after: skipped), existing index tests, real-path run of the built CLI (planted symlink absent from the written index) |
| REQ-core-28 (modified) | helper unit tests (escaping → refused, dangling → own path, regular → inside), readVaultNote window test (`.missing` while dangling → `.refused` once the outside target exists, never `.contents`), existing q-4 read tests unchanged |
