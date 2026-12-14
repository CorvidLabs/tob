---
change: the-tob-0-6-0-dogfood-closes-five-gaps-seat-list-honors-the-tob-seats-override-the-way-seat-show-does-tob-up-status
artifact: context
---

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
