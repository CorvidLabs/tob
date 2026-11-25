# Design — seats-harness

Follows the approved `docs/DESIGN-harness-layer.md` exactly; this slice is
its first implementation, no design changes.

- `Shell.run`: stream-read stdout/stderr on background queues while
  `waitUntilExit()` runs on the calling thread; bounded by a timeout
  parameter (default unchanged for existing callers).
- `Harness` protocol in TobKit with `SessionID`, `TurnHandle`, `Outcome`
  (done/blocked/error/message + `.no_turn`, `.unobserved`), `Transcript`.
- `HerdrHarness: Harness` shells out via the fixed `Shell.run`; decodes
  `hc --json` results with Codable structs.
- `Seat` struct + `SeatResolver` reading `~/.config/tob/tob.toml` via
  Toml parsing (add dependency or minimal parser — decide in implementation,
  prefer a tiny hand-rolled subset if no small Swift-TOML dep exists).
- Minimal CLI: `tob seat list`, `tob harness run <seat> <task>` (herdr only).

Deliberately deferred: rune-shell, provider registry internals, ledger.
