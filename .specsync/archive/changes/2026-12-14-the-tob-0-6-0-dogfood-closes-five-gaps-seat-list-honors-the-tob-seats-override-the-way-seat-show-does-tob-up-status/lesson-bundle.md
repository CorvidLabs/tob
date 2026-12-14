# Lesson bundle: the-tob-0-6-0-dogfood-closes-five-gaps-seat-list-honors-the-tob-seats-override-the-way-seat-show-does-tob-up-status

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: The tob 0.6.0 dogfood closes five gaps: seat list honors the TOB_SEATS override the way seat show does, tob up status prints DaemonError's plain description instead of error 0, tob vault init makes agents/ a git repo so a fresh vault can tob vault sync, tob daemon status keeps JOB SEAT and state in separate columns on long job names, and the README names tob up, tob update and tob morning-lessons in the binary's own words
- **Kind**: BugFix
- **Specs**: vault, core, daemon
- **Paths**: Sources/TobKit/Seat.swift, Sources/tob/Commands/Harness.swift, Sources/tob/Commands/Up.swift, Sources/TobKit/Vault.swift, Sources/tob/Commands/VaultLedger.swift, Sources/TobKit/Daemon.swift, README.md, Tests/TobKitTests/TobCommandTests.swift, Tests/TobKitTests/UpCommandTests.swift, Tests/TobKitTests/VaultTests.swift, Tests/TobKitTests/DaemonTests.swift, knowledge/journal/2026-12-14-morning-hygiene-sweep.md, knowledge/journal/2026-12-14-readme-stranger-lens-recheck-tob-0-6-0.md, knowledge/journal/2026-12-14-tob-dogfood-pass.md, specs/core/core.spec.md
- **Acceptance**: AC1: with TOB_SEATS pinned to a roster outside the config home, tob seat list prints that roster's seats (the same seats tob seat show resolves) instead of the default home's empty state; with no override it still prints the default-home empty-state line. AC2: tob up status with no daemon config prints 'scheduled jobs: none readable — daemon config not found: <path> (…)' — DaemonError's plain description — and never 'The operation could not be completed. (TobKit.DaemonError error 0.)'. AC3: after tob vault init on a fresh root, agents/ is a git repository and tob vault sync commits inside it (no 'fatal: not a git repository'); a second init neither re-inits nor overwrites. AC4: tob daemon status with a job name longer than its column keeps JOB, SEAT, SCHEDULE, LAST RUN and OUTCOME separated — no value glued to the next column, and a 'running since …' cell keeps its 'running' outcome separate. AC5: the README rows for tob up, tob update and tob morning-lessons match those commands' --help abstracts and usage. AC6: each fix ships a test that fails before the fix and passes after; the full suite and lint pass.

## Evidence

- Verification commit: `7495eb179226e02b1c7b822d678bbb215d72dbdf`
- Base commit: `8eaa872ca9a2916df48f104c575f1f840449b21d`
- Verified by: `specsync check --spec core --spec daemon --spec vault`

## From the change's context.md

# Context

The 2026-12-14 scratch-HOME dogfood of the installed `tob` 0.6.0 (quest q-21,
journal `knowledge/journal/2026-12-14-tob-dogfood-pass.md`) found five gaps where
the binary does not do what its own help text and the repo's docs say:

1. **q-21-1** — `tob seat list` read `$HOME/.config/tob/tob.toml` and said "no seats
   configured" while `tob seat show` read the pinned `TOB_SEATS` file. Cause:
   `SeatConfig.seats(inHome:)` (Sources/TobKit/Seat.swift) hardcodes `env: nil` into
   `SeatsConfig.seats`, while `SeatConfig.resolve` passes the caller's `env` through.
   `SeatList.run` (Sources/tob/Commands/Harness.swift) therefore never sees
   `TOB_SEATS`. REQ-core-25 already requires the override to "reach every resolver".
2. **q-21-2** — `tob up status` printed
   `scheduled jobs: none readable — The operation could not be completed. (TobKit.DaemonError
   error 0.)` — `error.localizedDescription` on a non-bridged Swift enum. `DaemonError`
   is `CustomStringConvertible` with a plain `description` (case 0 is `missingConfig`),
   and `DaemonCore.plain(_:)` already formats it. TOB-6 wants plain messages.
3. **q-21-3** — `tob vault init` does not `git init`, so `tob vault sync` exits 1 with
   `fatal: not a git repository`. The vault spec already documents `agents/` as its own
   git repo; the REQ-vault-7 delta makes init realize it.
4. **q-21-4** — `tob daemon status` glues columns together when a value overflows its
   width: `DaemonCore.statusTable`'s `column(_:_)` pads short values but appends nothing
   when `value.count >= width`, so a long job name runs into SEAT and a
   `running since <timestamp>` cell (longer than 22) glues onto the `running` outcome.
5. **q-21-5** — the README command reference lacked rows for `tob up`, `tob update` and
   `tob morning-lessons`; a draft of those rows (plus a `tob up` daemon bullet) is
   already in the working tree and must be kept and verified against the binary's own
   `--help` text.

Constraints: the working-tree README draft stays; `specs/*/requirements.md` is never
hand-edited (SpecSync materializes the approved delta); one checkout, branch
`q21-dogfood`; no push. Prior art: the 2026-12-11 sibling change made the
empty-roster status pointer name the resolved `TOB_SEATS`/`TOB_CONFIG_HOME` path —
same resolution family, different surface.

## From the change's design.md

# Design

One small fix per gap; no new seams, no architecture change.

## q-21-1 — seat list honors TOB_SEATS

- `SeatConfig.seats(inHome:env:)` (Sources/TobKit/Seat.swift) gains an `env: String?
  = nil` parameter passed through to `SeatsConfig.seats(inHome:env:)`, mirroring
  `SeatConfig.resolve`. The default keeps every existing caller byte-identical.
- `SeatList.run` (Sources/tob/Commands/Harness.swift) passes
  `ProcessInfo.processInfo.environment["TOB_SEATS"]`, exactly as `SeatShow.run` does.
  `SeatConfig.homeDirectory` already follows `TOB_CONFIG_HOME`, so home resolution is
  unchanged.

## q-21-2 — up status prints DaemonError's plain description

- Sources/tob/Commands/Up.swift, the scheduled-jobs catch (near line 292): replace
  `error.localizedDescription` with `DaemonCore.plain(error)` — the existing TobKit
  helper that returns `DaemonError.description` (e.g. `daemon config not found: <path>
  (create it, or point TOB_SEATS at a file with a [daemon] table and
  [[daemon.jobs]] entries)`), `SeatsError.description`, or `String(describing:)` as
  fallback. The seats catch on line 282 is left alone: `TeamRoster.load` only throws
  `TeamRosterError` for a malformed `team.toml`, a different error family the quest
  line does not name. Exit-code behavior is unchanged (the quest names the text, not
  the exit).

## q-21-3 — vault init makes agents/ a git repo

- New TobKit helper `Vault.ensureGitRepo(agentsDir:) -> Bool` (Sources/TobKit/Vault.swift):
  when `<agentsDir>/.git` is absent, runs `git init -q <agentsDir>` via `Shell.run` and
  returns true; when `.git` exists it does nothing and returns false. Never overwrites.
- `VaultInit.run` (Sources/tob/Commands/VaultLedger.swift) calls the helper after
  `Vault.createLayout` and prints one `initialized git repo <agents path>` line when it
  initialized — a new line only on the fresh-vault path, so the existing idempotence
  output (`nothing to create: …`) and the sorted `created <path>` contract are
  untouched. `Vault.createLayout` stays a pure filesystem function.

## q-21-4 — daemon status columns stay separate

- `DaemonCore.statusTable`'s local `column(_:_)` (Sources/TobKit/Daemon.swift): when
  `value.count >= width`, append one space after the value instead of nothing, so the
  next column always starts at a column boundary. Short values keep their current
  padding byte-for-byte (existing table tests pass unchanged); the header row and the
  recent-runs section are untouched.

## q-21-5 — README rows match the help

- Keep the working-tree draft rows for `tob up [status]`, `tob update [--force]` and
  `tob morning-lessons` (plus the `tob up` daemon bullet). Verify each against
  `tob <cmd> --help` from the built binary; correct any wording that does not match
  the binary's own words (the morning-lessons row currently says "and" where the help
  says "+").

## From the change's testing.md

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

## Where these lessons go

- `specs/vault/context.md`
- `specs/core/context.md`
- `specs/daemon/context.md`
