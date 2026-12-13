---
change: the-dashboard-s-quests-card-renders-the-quest-ledger-through-the-board-renderer-s-vocabulary-the-same-status-glyphs-and
artifact: testing
---

# Testing

# Testing

Planned pins (red first): glyph+label per quest/subquest matching quest list's
vocabulary; absent card on empty/missing ledger; esc() on all dynamic text;
unchanged page structure; byte-stable render. Full suite before handoff.

## Evidence (worker, 2026-12-13)

Red first:

- `swift test` before implementation: **exit 1** — 43 compile errors, all on
  the three missing APIs: `DashboardCollector.questRows` (14),
  `dashboardQuestsCard` (8), `DashboardSnapshot.quests` (8), plus cascades.
  The five pins are in `Tests/TobKitTests/DashboardTests.swift`.

Green after implementation:

- `swift test --filter DashboardTests`: 42 tests, 0 failures, **exit 0**.
- `swift test` (full suite): **816 tests, 0 failures, 1 skipped, exit 0**
  (162.8 s). DashboardTests went 37 → 42 with the five new pins.
- `python3 tools/lint_limits.py`: clean, **exit 0**; `fledge run lint`:
  **exit 0**. `fledge.toml` carries no fmt lane; the `test` lane's cmd is
  `swift test`, run above at exit 0 (fledge not re-run around it).
- `Sources/TobKit/Dashboard.swift` is 799 of the 800-line ceiling.

Real paths (TOB-9), `.build/debug/tob` against a fixture ledger written by
the real `tob quest new/sub/sub-done/block` writers:

- `tob dashboard run --once --data-dir <tmp>` with `TOB_QUESTS` = the fixture
  (q-1 waiting with two subquests, one done; q-2 blocked with a reason):
  **exit 0**; the page's `class=qtree` board is byte-identical to `tob quest
  list`'s output for the same ledger — glyphs, tree characters, labels and
  the blocked note.
- An empty `TOB_QUESTS` root: **exit 0**, no `>Quests` card, the page still
  starts `<!doctype html>`.
- A missing `TOB_QUESTS` root: **exit 0**, no card.
- The pins themselves run the real `QuestList` command (stdout captured
  through a pipe) and byte-compare its board with the collector's rows through
  `BoardRenderer.render`, so "matching what tob quest list shows" is pinned
  against the command, not a copy of its format.

The pins, as they shipped (`Tests/TobKitTests/DashboardTests.swift`):

- `testQuestsCardRendersTheSameBoardAsQuestListForTheSameLedger` (AC1/AC4)
- `testQuestsCardIsAbsentWhenTheLedgerIsEmptyOrMissing` (AC2/AC4)
- `testQuestsCardEscapesEveryDynamicStringThroughTheEscSeam` (AC3)
- `testQuestStatusWordsMapToTheBoardVocabularyTheWayQuestListMapsThem`
  (AC1 + REQ-core-board-4; a new `QuestStatus`/`Substatus` case fails it until
  the two tables are extended together)
- `testQuestsCardLeavesTheRestOfThePageUnchanged` (AC5; removing the card
  from the page with quests yields the page without them, byte for byte)
