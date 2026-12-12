---
change: the-dashboard-renders-a-party-card-each-seated-character-s-level-and-xp-toward-the-next-level-beside-every-model-s
artifact: testing
---

# Testing

Written before the build; the run log with real exit codes is appended below once
the commands have actually run. Nothing here claims a result that has not been
produced.

## The pins (planned)

- **One row per seated character, with the panel's numbers.** A temp directory
  carrying a seats file, one scorecard with a single `worker` row at
  `chough >= 50` and a task (one completion award, `completionAward` 40) and one
  seat with no evidence: the card carries both names, the awarded seat's row
  reads `40/<xpNext>`, its level equals `CharacterMath.level(forXp: 40, base: 100)`
  and its `xpNext` equals `CharacterMath.xpNext(forLevel:base:)` — the level math
  pinned against `CharacterScorecard`'s own curve, not against a constant typed
  into the test.
- **Reuse, not a second formula.** The same fixture through
  `CharacterCompute.state` gives the same `(level, xp, xpNext)` triple the card
  prints, which is the claim "the card reads the panel's sources".
- **Absent, two ways.** An empty seats roster renders no card; a missing, empty
  or unreadable `daily.jsonl` renders no card; both pages still start with
  `<!doctype html>`.
- **The newest day, per model.** Three days of rows where the mean of the
  recorded `generation_tps` differs from tokens ÷ seconds: the card carries the
  newest day's numbers only, and a seated model with no row on that day renders
  `0` rather than dropping out or showing the older day's rate.
- **No inline grid.** The rendered page carries no `style='grid-template-columns`,
  the stylesheet carries `.r5{grid-template-columns:…}`, the first row asks for
  its tracks with `class='row r1 r5'`, and the `@media (max-width:900px)` block
  names `.r1.r5`.
- **The real path (TOB-9).** `DashboardCollector.party(env:)` driven against a
  temp directory through `TOB_SEATS`, `TOB_WORKSPACE`, `TOB_LEDGER`,
  `TOB_CONFIG_HOME` and `TOB_USAGE` — the fixtures written in the shapes the real
  writers produce, including the recorder's full nine-key `daily.jsonl` row.

## The real page

`.build/debug/tob dashboard run --once` against a temp data directory holding a
fixture history, seats, scorecards and ledger, rendered in headless Chrome and
looked at: the card sits after Throughput, the numbers read as text, the level
chip and the bar agree, and nothing wraps or clips the values.

## Run log (real commands, real exit codes)

- `swift test --filter DashboardTests` — **32 tests, 0 failures**, exit 0. That
  is the 26 pins the module had plus the 6 new ones.
- `swift test` (full) — **772 tests, 1 skipped, 0 failures in 149.3 s**, exit 0.
- `fledge run lint` → `python3 tools/lint_limits.py` — **clean**, exit 0:
  "every file under 800 lines, every function at complexity 15 or under".
  `Sources/TobKit/Dashboard.swift` is **799 of 800** after the four added lines;
  the new logic is `Sources/TobKit/DashboardParty.swift` (322 lines).
- `fledge run test` — **exit 0** (146.8 s), the repository's own lane.
- `chough cases check` — **refuses**, non-zero: `requirement REQ-dashboard-5 not
  found in specs/dashboard/requirements.md … refused:native-draft: Linking a
  requirement from the approved delta needs native state approved, implementing
  or verifying; it is draft.` That is the gate working: the cases file links a
  requirement the delta adds, and the delta materializes only at the scope
  approval, which is held for Leif. Nothing was worked around.
- `chough change ready <id>` — **exit 0**, "Nothing is missing." (with the
  approval still open, as it must be).
- **The real page, not only the helpers** (TOB-9). `.build/debug/tob dashboard
  run --once`, exit 0 each time, against a temp home pointed at fixture seats,
  scorecards, ledger and `daily.jsonl` through `TOB_SEATS`, `TOB_WORKSPACE`,
  `TOB_LEDGER`, `TOB_USAGE` and `TOB_CONFIG_HOME`:
  - a four-seat roster (glm53, qwen4, bonsai, grok) with three recorded days →
    the card renders after Throughput in a five-track row
    (`class='row r1 r5'`), with `GLM53` and `QWEN4` at `Lv 2 · 160/174` (four
    completion awards × 40), `BONSAI` and `GROK` at `Lv 1 · 0/83`, and the model
    lines `Qwen4-35B-A3B 409.4K 94.2`, `GLM-5.3-Flash 138.9K 56.0`,
    `Ternary-Bonsai-2.5… 125.4K 32.8`, `grok-cli 0 0.0`;
  - the same roster with an **empty history** → no Party card and no Throughput
    card, the page's own three-track first row, still `<!doctype html>`, exit 0;
  - a roster whose seats file declares nothing with an **empty roster** → no
    Party card, Throughput still there at `r1 r4`, exit 0.
  The first page was rendered in headless Chrome and looked at
  (`--screenshot`), so the layout was seen and not only asserted: the card sits
  after Throughput, the level chips and the bars agree, the numbers read as
  text and nothing wraps out of the card.

## The pins, as they shipped
