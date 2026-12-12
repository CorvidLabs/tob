---
change: the-dashboard-renders-a-party-card-each-seated-character-s-level-and-xp-toward-the-next-level-beside-every-model-s
artifact: tasks
---

# Tasks

One worker owns every path in this change (`plan.md`, single increment, no fork:
the card, its collector and its pins share one file).

1. **Red first.** (done — the test target failed to compile with `cannot find 'dashboardPartyModelRates' in scope` and `type 'DashboardCollector' has no member 'party'`, exit 1, before a line of the feature existed). `Tests/TobKitTests/DashboardTests.swift`: the party pins,
   written while `DashboardParty` does not exist, so the test target fails to
   compile with `cannot find 'DashboardParty' in scope`. The pins: one row per
   seated character with the level and XP the panel's math gives; an empty roster
   and an empty history each render no card; the per-model tok/s comes from the
   newest day with an honest `0` for a seated model that did not run; no inline
   `grid-template-columns`; the five-track row still stacks below 900px.
2. **Model rates.** (done). `Sources/TobKit/DashboardParty.swift`:
   `dashboardPartyModelRates(_:)` — the newest recorded day, per model, tokens ÷
   seconds, `0` when there are no seconds. Pure, no file, no clock.
3. **The collector read.** (done). The same file: `dashboardPartySeats(env:)`,
   `DashboardCollector.party(env:)` over the scorecard files (seat plus
   `[names]` aliases), the evidence ledger and `xp.toml`, calling
   `CharacterCompute.state` per seated character; every source optional.
4. **The card.** (done). The same file: `dashboardPartyCard(_:)` and
   `dashboardRowTracks(cards:)`, in the page's existing markup vocabulary.
5. **Wire the page.** (done — 4 lines added across five hunks; `Dashboard.swift` is 799 of 800). `Sources/TobKit/Dashboard.swift`: the snapshot field, the
   collect line, the card after `\(trend)`, the track class, and the `.r5` /
   `@media` stylesheet lines. Check the line count against the 800-line ceiling.
6. **Green and the repository's lanes.** (done — `swift test` 772/1 skipped/0, `--filter DashboardTests` 32/0, `fledge run lint` clean, `fledge run test` exit 0). `swift test`, 
   `python3 tools/lint_limits.py`, `fledge run test`, `fledge run lint`, with the
   real exit codes recorded in `testing.md`.
7. **The real page.** (done — three `tob dashboard run --once` renders, the first screenshotted in headless Chrome). `.build/debug/tob dashboard run --once` against a temp data
   directory with fixture seats, scorecards, ledger and `daily.jsonl`; the
   rendered card read in headless Chrome, not only asserted.
8. **Records.** (done — changelog, spec file list, cases file, artifacts, delta, checkpoint). `changelog.d/2026-12-12-dashboard-party-card.md`,
   `specs/dashboard/dashboard.spec.md`'s file list,
   `.chough/cases/dashboard.party.cases.toml`, this change's artifacts, and
   `chough checkpoint --native-change <id>`.

## Human gate

Scope approval of this change, held for Leif. Nothing in this list waits on it
except the approval itself: the build, the lanes and the real-page render are
independent preparation and run while the gate is open. The runtime-XP question
in `design.md` is asked at that same gate.
