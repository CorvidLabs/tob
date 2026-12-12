---
change: the-dashboard-renders-a-party-card-each-seated-character-s-level-and-xp-toward-the-next-level-beside-every-model-s
artifact: plan
---

# Plan

## Approach

One new file holds every new symbol; `Dashboard.swift` gains four lines. The
party data is assembled by a collector function over local files and pure
helpers, so it is testable without a server, a browser or the live machine.

1. **`Sources/TobKit/DashboardParty.swift` (new).**
   - `DashboardPartyMember` — `name`, `level`, `xp`, `xpNext`, `model`,
     `tokens`, `tokPerSecond`, `rows` (scorecard + ledger row counts for the
     hover title).
   - `DashboardParty` — `day` (`yyyy-MM-dd`, `""` when the history has no row),
     `members`, `ledgerUnreadable`.
   - `dashboardPartyModelRates(_ rows: [OmlxUsageRow]) -> (day: String,
     rates: [DashboardPartyModelRate])` — the newest recorded day, one entry per
     model recorded that day, tokens and seconds summed per model,
     `tokPerSecond = seconds > 0 ? tokens / seconds : 0`. Pure.
   - `dashboardPartySeats(env:) -> [Character]` — the seats config roster mapped
     through `SeatsConfig.character(for:)`, sorted by id: the same roster
     `tob agent status` renders, read through the same reader.
   - `DashboardCollector.party(env:) -> DashboardParty` — reads the scorecard
     files (seat file plus `[names]` aliases through `XpSourcesConfig.resolveName`),
     the evidence ledger and `xp.toml`, and calls `CharacterCompute.state` per
     seated character. No runtime sources (see `design.md`).
   - `dashboardPartyCard(_ party: DashboardParty) -> String` — the card, or `""`
     when the roster or the history is empty.
   - `dashboardRowTracks(cards: Int) -> String` — `""`, `" r4"` or `" r5"`.
2. **`Sources/TobKit/Dashboard.swift`.** `DashboardSnapshot` gains
   `party: DashboardParty`; `DashboardCollector.collect` sets it; `html()`
   interpolates `dashboardPartyCard(s.party)` after `\(trend)`; `.r1`'s track
   class comes from `dashboardRowTracks`; the stylesheet gains `.r5{…}` on the
   existing `.r1`/`.r4` line and `.r1.r5` in the `@media (max-width:900px)` rule.
   Four added lines keep the file at 799 of 800.
3. **Tests** in `Tests/TobKitTests/DashboardTests.swift`, red first, beside the
   throughput pins, including a real-path pin that drives `DashboardCollector.party`
   against a temp directory (TOB-9).
4. **Records** — the `changelog.d` entry, `specs/dashboard/dashboard.spec.md`'s
   file list, `.chough/cases/dashboard.party.cases.toml`, and this change's
   artifacts and delta.

Size: one increment, roughly the size of q-13-2's throughput card (that change
was five tasks and one file of new logic; this one adds a second source family —
the character evidence — on top). The main uncertainty is not the code but the
runtime-XP gap in `design.md`, which is a product decision, not an estimate.

## Out of scope

- The panel's live runtime XP (today's requests attributed per seat, the
  own-session tok/s). Adding it means moving `AgentStatus.requestsBySeat` and
  `runtimeSources` into TobKit — a second change, touching
  `Sources/tob/Commands/AgentStatus.swift`, and a second approval.
- Any change to `CharacterCompute`, `CharacterMath`, the scorecard or ledger
  readers, `SeatsConfig`, `XpSourcesConfig` or `OmlxUsageHistory`. They are
  consumed as they ship.
- Writing anything: the card is read-only, like the rest of the page. No state
  file, no cache, no new LaunchAgent behaviour.
- A level-up indicator, an XP history, a per-seat quest line, or the party table
  `tob agent status` prints below the roster.
- Per-seat cost, latency or confidence; the recall and ratings cards keep their
  own sources.
- The pre-existing `tob agent status --json` parse failure recorded in
  `context.md`. Not this change's, and the card does not route through it.

## Steps

1. Red first: add the party pins to `Tests/TobKitTests/DashboardTests.swift`
   while `DashboardParty` does not exist yet, and watch them fail to compile.
2. Write `Sources/TobKit/DashboardParty.swift`: the pure model-rate helper first
   (it needs no file), then the collector read, then the card markup.
3. Wire the page in `Sources/TobKit/Dashboard.swift` and check the file's line
   count against the 800-line ceiling.
4. Green the pins, then run the repository's own lanes: `swift test`,
   `python3 tools/lint_limits.py`, `fledge run test`, `fledge run lint`.
5. Render the real page headless: `.build/debug/tob dashboard run --once`
   against a temp data directory with fixture `daily.jsonl`, seats, scorecards
   and ledger, and read the rendered card (screenshot, not assertion only).
6. Records: changelog, spec file list, cases file, this change's artifacts, and
   the checkpoint's native-change binding.

## Risks

- **The runtime-XP gap.** A reviewer or an operator comparing the page with
  `tob agent status` on a busy machine will see two different levels for the same
  seat. Mitigation: the caption says `xp from evidence`, the hover title carries
  the row counts, and the gap is an explicit question at the gate.
- **Two derivations of the scorecard alias rule.** The card re-reads
  `<seat>-scores.jsonl` and the `[names]` aliases; the panel does the same in the
  executable. If that rule changes in one place the other drifts. Mitigation:
  the card uses `XpSourcesConfig.resolveName` (the same pure helper) rather than
  its own string matching, and the pin drives the real reader.
- **Five tracks on a narrow window.** Mitigation: the tracks are a class and the
  media rule names `.r1.r5`, pinned by a test that reads the rendered CSS.
- **`Dashboard.swift` has one line of headroom left.** Any future addition must
  move code out. Recorded for the librarian, not solved here.

## Constraints consulted

- `CONTRIBUTING.md` — Swift 6 strict concurrency, 800 lines per file, cyclomatic
  complexity 15, "test the real path".
- `specs/dashboard/requirements.md` — REQ-dash-2 (optional everything),
  REQ-dash-4 (self-contained page, nothing by color alone), REQ-dashboard-4
  (the day's speed is tokens ÷ seconds, never a mean of `generation_tps`).
- `hi/tob.md` — TOB-1, TOB-9, TOB-12.
- The q-13-2 lesson bundle — the recorder's full nine-key row shape in any
  hand-written `daily.jsonl` fixture, and the inline-grid-style rule.
- `tools/lint_limits.py` — the file ceiling the wiring has to respect.

## Open for the human, not decided here

**Does the card's XP have to match `tob agent status` exactly?** As scoped, it
matches on the evidence side and omits the panel's two live runtime bars,
because those are computed in the executable target and re-deriving them in
TobKit is out of scope. On this machine the two agree today (every seat's
runtime XP is 0); on a machine where seats are generating, they will not. The
alternative is a follow-up change that moves the panel's runtime attribution
into TobKit so both surfaces call one function.
