---
change: the-tob-0-6-0-dogfood-closes-five-gaps-seat-list-honors-the-tob-seats-override-the-way-seat-show-does-tob-up-status
artifact: design
---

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
