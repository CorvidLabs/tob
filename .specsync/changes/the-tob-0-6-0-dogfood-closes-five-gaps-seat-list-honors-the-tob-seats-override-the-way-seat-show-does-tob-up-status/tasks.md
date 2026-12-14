---
change: the-tob-0-6-0-dogfood-closes-five-gaps-seat-list-honors-the-tob-seats-override-the-way-seat-show-does-tob-up-status
artifact: tasks
---

# Tasks

Red-first: each fix lands with a test that fails before the fix and passes after.
Old-input compatibility: every touched reader keeps its pre-change behavior for
inputs the change does not target (default env, short column values, existing
vault layout, absent override).

- [x] T1 (q-21-1) — `SeatConfig.seats` gains `env: String? = nil` passed through to
  `SeatsConfig.seats`; `SeatList.run` passes `TOB_SEATS`. Test: with `TOB_SEATS`
  pinned to a temp roster and `TOB_CONFIG_HOME` pinned elsewhere, `SeatList` (real
  handler, captured stdout) prints the temp roster's seat; `SeatShow` resolves the
  same seat; with no override the default-home empty-state line still prints.
- [x] T2 (q-21-2) — Up.swift scheduled-jobs catch uses `DaemonCore.plain(error)`.
  Test: `UpCommand.readiness(failures: [], settleSeconds: 0)` under a temp config
  home with no daemon config prints `daemon config not found` and never
  `The operation could not be completed` / `error 0`.
- [x] T3 (q-21-3) — `Vault.ensureGitRepo(agentsDir:)` helper; `VaultInit.run` calls it
  after `createLayout` and prints `initialized git repo <path>` when it initialized.
  Tests: helper unit (fresh dir -> true + `.git` exists; second call -> false);
  command path (`VaultInit.run` with `TOB_VAULT` temp -> `agents/.git` exists,
  second run prints the nothing-to-create line and does not re-init); `VaultSync.run`
  commits inside the init-created repo (local git identity set in the test repo).
- [x] T4 (q-21-4) — `statusTable` column separator when the value overflows its width.
  Test: a job whose name exceeds 20 chars and a running marker keep every column
  separated (assert the exact row shape); an all-short-values table renders
  byte-identically to before (existing tests cover this; one new pin asserts it).
- [x] T5 (q-21-5) — keep the working-tree README draft; verify the three rows against
  `tob up --help`, `tob update --help`, `tob morning-lessons --help` from the built
  binary and correct wording drift (morning-lessons "+" vs "and").
- [x] T6 — focused checks run and green: `fledge run test` (856 tests, 1 skipped,
  0 failures) and `fledge run lint` (clean); this repo has no fmt task. The planned
  changelog entry and chough cases file are NOT in the approved `affected_paths`, so
  they are excluded rather than widen the approved scope — recorded as test debt in
  `testing.md`. The existing case `TC-vault-init-idempotence` (REQ-vault-7) is the
  in-scope chough regression; the seat-list and daemon-status lines are pinned by
  their XCTest tests in the suite.
- Human gate (plain text, not a checkbox): scope approval of this change was Leif's
  decision, relayed and recorded through the chough gate (actor 0xLeif; the record
  itself notes it is a relayed claim). The implementation review gate is likewise a
  human decision; this worker does not record it.
