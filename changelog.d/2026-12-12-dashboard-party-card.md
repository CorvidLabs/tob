# Changelog — the dashboard's party card: each seat's level and XP beside every model's tok/s

- **Added (dashboard)**: the page grows a **Party** card after Throughput
  (REQ-dashboard-5, quest q-13-4). One row per **seated character** — the name,
  a `Lv` badge and the XP total against the XP the next level needs — and one
  line per **model**: its completion tokens on the newest recorded day of the
  usage history and that day's **generation tok/s**, that model's summed
  `completion_tokens` over its summed `generation_seconds`.
- **The levels are the panel's levels.** They come from
  `CharacterCompute.state` — the same call the agent-status panel makes — over
  the same sources it reads: the per-seat scorecard files under
  `<workspace>/docs/evidence` (plus the files the operator's `[names]` map
  resolves to a seat), the evidence ledger and `xp.toml`. The card does not
  carry a second XP formula. What it does **not** carry is the panel's two live
  runtime bars (today's oMLX requests attributed per seat, and the own-session
  tok/s): those are computed in the `tob` executable, which TobKit cannot call,
  and re-deriving them here would be a second implementation of the same rule.
  The card's caption says what its XP is, so a seat that is generating can read
  lower on the page than in `tob agent status` — and the reader can see why.
- **Details**: the seat → model join accepts the seats file's provider prefix
  (`omlx/Qwen4-35B-A3B-oQ6e-mtp` ↔ the history's `Qwen4-35B-A3B-oQ6e-mtp`); a
  seat whose model is not an oMLX model id reads an honest `0`. A seated model
  with no row on the newest day still gets a line at `0` rather than borrowing
  an older day's rate. Every number is text, every row carries a hover title,
  nothing is conveyed by color alone, and the card adds no asset and no script —
  it reuses the page's inline CSS vocabulary and asks the first row for five
  tracks with a class, so the `@media (max-width:900px)` rule still stacks it.
- **Degrades like every other source**: no seats, an unreadable seats file, an
  unreadable `xp.toml`, or a history with no readable row mean **no card at
  all**, never an error and never a failed build (REQ-dash-2). A ledger that
  cannot be read is reported as unreadable instead of being paid as zero.
  Verified end to end: `tob dashboard run --once` against a four-seat, three-day
  fixture (the card renders with levels, XP bars and per-model rates), against
  an empty history and against an empty roster (no card, page still builds).
- **Where the code lives**: `Sources/TobKit/DashboardParty.swift` owns the
  party's collection and the card markup; `Sources/TobKit/Dashboard.swift`
  gained the snapshot field, the collect read, the card call, the first row's
  track class and the stylesheet's two tracks (11 lines added, 7 removed), and
  stays under the repository's 800-line file ceiling at 799. Five new pins in
  `DashboardTests` (32 in the suite, up from 27; one pre-existing media-rule pin
  updated). The two review rounds added five more, taking the suite to 37: a
  seat's provenance is its own events and its own scorecard file (a live seat is
  never paid from the scorecard the legacy `[names]` map points at), an
  unverified ledger chain is marked, a seat joins the history's exact model row
  before a looser suffix match, and the row's track names are pinned to the
  tracks the stylesheet carries.
