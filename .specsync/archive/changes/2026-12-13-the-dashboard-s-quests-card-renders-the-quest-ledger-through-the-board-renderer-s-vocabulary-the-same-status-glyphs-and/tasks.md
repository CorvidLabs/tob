---
change: the-dashboard-s-quests-card-renders-the-quest-ledger-through-the-board-renderer-s-vocabulary-the-same-status-glyphs-and
artifact: tasks
---

# Tasks

# Tasks

- [x] Chough session 2026-12-13-tob18-dashboard-quests-card bound to TOB-18
- [x] SpecSync change created; interview answered; delta REQ-dashboard-6 drafted
- [x] Red-first pins (worker) — done 2026-12-13. Five pins in
  `Tests/TobKitTests/DashboardTests.swift`: byte-identical board against the
  real `QuestList` output for the same on-disk fixture (AC1/AC4); absent card
  on empty, missing and unreadable ledger (AC2/AC4); `esc()` seam on a
  `<script>` goal, a tagged subquest goal and an `<img>` blocked reason (AC3);
  the quest/subquest status → `BoardStatus` mapping table (AC1 +
  REQ-core-board-4); the rest of the page unchanged bytestream (AC5). Red:
  `swift test` before implementation exited 1 with 43 compile errors, all on
  the three missing APIs (`DashboardCollector.questRows`,
  `dashboardQuestsCard`, `DashboardSnapshot.quests`).
- [x] Implementation (worker) — done 2026-12-13.
  `Sources/TobKit/DashboardQuests.swift`: the collect read goes through the
  same TobKit quest reading `tob quest list` uses (`Quest.questsRoot` +
  `Quest.listQuests` + `Quest.subs`, same `$TOB_QUESTS` resolution — reuse, no
  re-parse) and builds the command's own `BoardRow`s; the card renders
  `BoardRenderer.render(rows:color:false)` through `DashboardRenderer.esc`.
  `BoardRenderer` untouched — still pure. `Sources/TobKit/Dashboard.swift`:
  two added lines (797 → 799 of the 800 ceiling — snapshot field, collect
  line), the card inlined in the r2 section after Now and next, and the
  `.qtree` monospace rule appended to an existing stylesheet line. Own file
  because `Dashboard.swift` sits at the ceiling — the REQ-dashboard-5 party
  card pattern.
- [x] Full suite + lint + evidence (worker) — done 2026-12-13. `swift test`:
  816 tests, 0 failures, 1 skipped, exit 0 (DashboardTests 37 → 42).
  `python3 tools/lint_limits.py` and `fledge run lint`: clean, exit 0. Real
  path: three `.build/debug/tob dashboard run --once` renders (fixture / empty
  / missing `TOB_QUESTS`), all exit 0; the fixture page's board is
  byte-identical to `tob quest list` for the same ledger. Evidence rows in
  `testing.md`.
