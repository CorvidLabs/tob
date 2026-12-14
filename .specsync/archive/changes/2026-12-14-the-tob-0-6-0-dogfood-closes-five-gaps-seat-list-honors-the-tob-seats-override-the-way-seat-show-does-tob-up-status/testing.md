---
change: the-tob-0-6-0-dogfood-closes-five-gaps-seat-list-honors-the-tob-seats-override-the-way-seat-show-does-tob-up-status
artifact: testing
---

# Testing

Every fix is pinned by a test that fails before the fix (red recorded) and passes
after (green recorded), per TOB-9 (real handlers, not only helpers).

- Seat list (q-21-1): `TobCommandTests` — the real `SeatList` handler with captured
  stdout under a `TOB_SEATS` pin to a temp roster (the PartyCastTests
  env/stdout-capture pattern). Red: list printed the config home's own roster and
  ignored the override. Green: the override roster's seat (`q21-override-seat`)
  prints and the `no seats configured` line is absent. Parity with `seat show` is
  via `TOB_SEATS`; the companion `TOB_CONFIG_HOME` question is flagged in the report
  (`seat show` does not honor it either, so exact parity is the `TOB_SEATS` path).
- Up status (q-21-2): `UpCommandTests` — `UpCommand.readiness(failures: [],
  settleSeconds: 0)` with `TOB_SEATS` pinned to a path that does not exist (launchd
  seams per the file's setUp). Red: the line contains `The operation could not be
  completed. (TobKit.DaemonError error 0.)`. Green: `daemon config not found: <path>`
  and no `error 0`.
- Vault init/sync (q-21-3): `VaultTests` — `Vault.ensureGitRepo` unit pins
  (fresh/existing), `VaultInit.run` command pin with `TOB_VAULT` temp (`.git`
  exists; idempotent second run; `initialized git repo` line), and `VaultSync.run`
  committing inside the init-created repo. Red before the helper exists.
- Daemon status (q-21-4): `DaemonTests` — `DaemonCore.statusTable` with a >20-char
  job name and a running marker: the job name is asserted separated from the seat
  (name + space + seat) and the running outcome from its timestamp (a ` running`
  suffix). Short-value tables are unchanged (the existing status-table tests pin
  that). Red: glued columns.
- README (q-21-5): manual verification against the built binary's `--help`
  (`tob up --help`, `tob update --help`, `tob morning-lessons --help`); the rows
  match the binary's own words. No test pins prose; the help-surface tests
  (`TobHelpSurfaceTests`) keep the registered surface honest.
- Suite: `fledge run test` (swift test) and `fledge run lint`
  (tools/lint_limits.py) must pass with the real counts recorded in the session.
- Chough cases: no new cases file is created. `.chough/cases/` is not in the
  approved `affected_paths`, and authoring one would widen the approved scope
  (dispatch: "Do not widen the approved scope"). `chough cases select` for this
  scope selects the existing `TC-vault-init-idempotence` (REQ-vault-7,
  `.chough/cases/vault.cases.toml`), run as the proportionate regression for the
  vault-init change. The seat-list (REQ-core-25) and daemon-status (REQ-daemon-4)
  lines have no existing case; their regression coverage is the XCTest pins above.

## Test debt

- REQ-core-25 (seat list) and REQ-daemon-4 (daemon columns) have no chough case
  definition. Authoring `.chough/cases/core.*` / `.chough/cases/daemon.*` files is
  outside the approved `affected_paths`, so this change records the debt instead of
  widening scope. The behavior is pinned by
  `testSeatListHonorsTheTOBSeatsOverrideLikeSeatShow` and
  `testStatusTableKeepsColumnsSeparateWhenValuesOverflowTheirWidth`, both in the
  suite. q-21-2 (up status) and q-21-5 (README) modify no requirement (a plain-error
  bug fix and a documentation fix), so they carry no delta requirement and no case.
- The planned changelog entry (`changelog.d/…`) is likewise not in the approved
  `affected_paths` and is omitted.

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-core-25 | `Tests/TobKitTests/TobCommandTests.swift`: `testSeatListHonorsTheTOBSeatsOverrideLikeSeatShow` — the real `SeatList` handler prints the `TOB_SEATS` override roster's seat (red before the fix: the default-home roster; `SeatShow` resolves the same seat) |
| REQ-vault-7 | `Tests/TobKitTests/VaultTests.swift`: `testVaultInitMakesAgentsAGitRepoSoSyncWorks` — `VaultInit.run` leaves `agents/` a git repo and `VaultSync.run` commits inside it (red before: "fatal: not a git repository"); plus `testEnsureGitRepoInitsOnceAndNeverReInits` |
| REQ-daemon-4 | `Tests/TobKitTests/DaemonTests.swift`: `testStatusTableKeepsColumnsSeparateWhenValuesOverflowTheirWidth` — a >20-char job name and a running marker keep JOB/SEAT/state columns separated (red before: glued columns) |
