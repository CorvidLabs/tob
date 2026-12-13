# Lesson bundle: the-dashboard-s-quests-card-renders-the-quest-ledger-through-the-board-renderer-s-vocabulary-the-same-status-glyphs-and

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: The dashboard's quests card renders the quest ledger through the board renderer's vocabulary: the same status glyphs and labels as quest list, HTML-escaped, tree structure preserved, card absent when no quests exist
- **Kind**: Feature
- **Specs**: dashboard
- **Paths**: Sources/TobKit/Dashboard.swift, Sources/TobKit/DashboardQuests.swift, Tests/TobKitTests/DashboardTests.swift
- **Acceptance**: AC1: the dashboard's quests card renders each quest and subquest with the shared BoardStatus glyph AND text label (done ✅, active 🟢, waiting ⬜, blocked ⛔) matching what tob quest list shows for the same ledger — never glyph alone, never color-only. AC2: the card is absent (not an empty shell) when the ledger holds no quests. AC3: all dynamic text is HTML-escaped through the dashboard's esc() seam; the board vocabulary's tree characters render correctly in the page (or their HTML-safe equivalent, pinned). AC4: the collect pass reads the same quest root tob quest list reads; a missing/unreadable ledger renders the absent card, never a crash. AC5: the rest of the dashboard page is unchanged (same panels, same data); full test suite passes.

## Evidence

- Verification commit: `e1a3950c0595095bd54dc3c74e15dc50361bc9e4`
- Base commit: `1a6c073d269811121908283d0f7f1578e97158a7`
- Verified by: `specsync check --spec dashboard`

## From the change's context.md

# Context

# Context

q-18-4 completes criterion TOB-18: q-18-1 (PR #148) delivered the shared renderer
and quest list; q-18-3 (PR #150) put the agent surfaces on the same vocabulary.
This change adds the dashboard's quests card on the same vocabulary, which also
delivers q-16-1 of the dashboard mission control quest. Constraints: the page's
esc() seam for all dynamic text, card absent when no quests, collect pass reads
the same quest root as tob quest list, other cards unchanged. Lessons: delta
sub-headings must be #### (level 4); keep the renderer pure; golden pins.

## From the change's testing.md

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

## Where these lessons go

- `specs/dashboard/context.md`
