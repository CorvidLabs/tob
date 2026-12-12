# Lesson bundle: the-dashboard-renders-a-party-card-each-seated-character-s-level-and-xp-toward-the-next-level-beside-every-model-s

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: The dashboard renders a party card: each seated character's level and xp toward the next level beside every model's generation tok/s on the newest recorded day
- **Kind**: Feature
- **Specs**: dashboard
- **Paths**: Sources/TobKit/DashboardParty.swift, Sources/TobKit/Dashboard.swift, Tests/TobKitTests/DashboardTests.swift, .chough/cases/dashboard.party.cases.toml, changelog.d/2026-12-12-dashboard-party-card.md, specs/dashboard/requirements.md, specs/dashboard/dashboard.spec.md, specs/dashboard/history/, .specsync/changes/ (this change's records)
- **Acceptance**: With a seated roster and a usage history present, the rendered page carries one Party card after the Throughput card: one row per seated character carrying the character's name, a level badge and the xp total against the xp the next level needs, computed by the same CharacterCompute.state call the agent-status panel makes over the same scorecard, ledger and xp.toml sources; a per-model line carries that model's generation tok/s on the newest recorded day of the usage history (that day's summed tokens over that day's summed generation seconds, and an honest 0 when the model has no row that day or no generation seconds, never nan); the card is absent and the page still builds from <!doctype html> when the seats roster is empty or the usage history holds no readable row; the card adds no inline grid-template-columns style and the page's narrow-window rule still stacks the first row; no secret is printed and nothing is conveyed by color alone.

## Evidence

- Verification commit: `2438b07eb08e9366bf5b6f5a34256f117884e545`
- Base commit: `3d48254be58faad9d50627f577f61922dff067ca`
- Verified by: `specsync check --spec dashboard`

## From the change's context.md

# Context

Quest q-13-4 (q18). The dashboard page (`tob dashboard run`, REQ-dash-1) renders
seven cards; the newest, "Throughput" (REQ-dashboard-4, PR #132), reads
`daily.jsonl`, the usage history `tob omlx usage` writes. Nothing on the page
shows the **party**: the seated characters, their levels, or what each model is
generating right now. `tob agent status` knows all of it; the page does not.

Measured on this machine before any edit:

- The seats roster is `~/.config/tob/tob.toml` (`[seats.*]`, `TOB_SEATS`
  override): seven seats — glm53, qwen4, bonsai, bonsai-review, grok,
  weekly-facts, rune-smoke. `tob agent status` prints
  `BONSAI Lv 4 · 366/388 xp` and friends.
- The XP the panel prints comes from `CharacterCompute.state(character:rows:
  source:config:now:ledgerEvents:xpSources:runtime:liveSeats:)`
  (`Sources/TobKit/CharacterScorecard.swift`), fed by three sources read in
  `Sources/tob/Commands/AgentStatus.swift`: the per-seat scorecard files
  `<TOB_WORKSPACE>/docs/evidence/<seat>-scores.jsonl` (plus alias files through
  `XpSourcesConfig.resolveName`), the evidence ledger
  `~/.local/share/tob/ledger/events.jsonl`, and `xp.toml`.
- **The runtime inputs live in the executable target, not in TobKit.** The
  panel's two live bars — today's oMLX requests attributed per seat
  (`AgentStatus.requestsBySeat`) and the own-session tok/s
  (`AgentStatus.runtimeSources`) — are computed in `Sources/tob/Commands/`,
  which TobKit cannot depend on. This is the one real constraint on the design
  and it is carried to the gate as an open question (see `plan.md`).
- `~/.local/share/tob/usage/daily.jsonl` holds three rows, all `2026-12-11`:
  GLM-5.3-Flash-oQ4e-mtp (138 923 tok / 2480.09 s / 56.015 tps),
  Qwen4-35B-A3B-oQ6e-mtp (409 420 / 4344.57 / 94.237),
  Ternary-Bonsai-2.5-27B-mlx-2bit (125 390 / 3824.18 / 32.789). For each,
  tokens ÷ seconds equals the recorded `generation_tps`.
- A seat's `model` is written with the provider prefix (`omlx/Qwen4-35B-A3B-…`)
  while a usage row's `model` carries no prefix, so the two need a documented
  join. Grok's model is `grok-cli (SuperGrok/X Premium subscription)` and joins
  nothing.
- `~/.config/tob/` holds no `xp.toml`, so `XpSourcesConfig.load` returns
  `.default` here; `~/.local/share/tob/characters` does not exist, and nothing
  in the tree writes it, so the stored character block is not a source.

What a session picking this up mid-flight needs:

- `Sources/TobKit/Dashboard.swift` is **795 lines of an 800-line ceiling**
  (`tools/lint_limits.py`), so every new symbol goes in a new
  `Sources/TobKit/DashboardParty.swift`, exactly as q-13-2 did for the
  throughput card.
- The q-13-2 lesson still holds: a hand-written `daily.jsonl` fixture needs the
  recorder's **full nine-key row shape** or `OmlxUsageHistory.read` skips it
  (`cache_efficiency, completion_tokens, date, generation_seconds,
  generation_tps, model, prompt_tokens, requests, total_tokens`).
- `DashboardTests.swift` already carries the `usageRow(_:…)` fixture helper and
  the throughput pins; the party pins go beside them.
- `tob agent status --json` (the bare-verb roster form) exits 1 with
  "Unknown option '--json'" on this build — only `tob agent <seat> status
  --json` parses. Pre-existing, outside this change, recorded here so nobody
  routes the card through a subprocess of a broken form.

## From the change's design.md

# Design

The page owns its visual language already — inline CSS, one hue, values as text
next to their label, `icon + label` never color alone, a hover title on anything
dense. This card adds no pattern: it is one more card built from the pieces the
page already has (`.card`, `.bars`, `.brow`, `.bl`, `.bt`, `.bf`, `.bv`, `.chip`,
`.cap`, `.muted`), plus one new grid-track class for the first row, the same move
q-13-2 made when it added `.r4`.

## Where it sits

After "Throughput", in the same first row. The two cards answer the same
question at different altitudes — Throughput is the machine's day, Party is who
is on it — so a reader meets them in that order.

```
┌ Party                    12-11 · xp from evidence ────────┐
│ QWEN4  (Lv 4) ▓▓▓▓▓▓▓▓░░░░  315/388        94.2 tok/s    │
│ GLM53  (Lv 2) ▓▓▓▓▓▓▓▓▓░░░  145/174        56.0 tok/s    │
│ BONSAI (Lv 4) ▓▓▓▓▓▓▓▓▓▓░░  366/388        32.8 tok/s    │
│ GROK   (Lv 1) ▓▓▓▓░░░░░░░░   40/83          0 tok/s      │
│                                                            │
│ models · tokens on 12-11 · tok/s = tokens ÷ gen seconds    │
│ Qwen4-35B-A3B-oQ6e-mtp          409.4K      94.2 tok/s    │
│ GLM-5.3-Flash-oQ4e-mtp          138.9K      56.0 tok/s    │
│ Ternary-Bonsai-2.5-27B-mlx-2bit 125.4K      32.8 tok/s    │
└────────────────────────────────────────────────────────────┘
```

The seat rows use the page's existing `.brow` grid (`88px 1fr 46px`): the name
and the level chip in the label cell, the XP bar between them, the `cur/next`
count in the value cell. The model lines reuse `.brow` again with the model's
tok/s in the value cell and its token count in the hover title, printed through
the existing `dashboardUsageTokenCount` so `138.9K` reads the same on both cards.

Nothing is color-only: the level is a `Lv 4` chip in words, the XP is `315/388`
in words, the rate is `94.2 tok/s` in words, and the bar is decoration beside
numbers that already say it.

## What each number means

- **Level and XP.** `CharacterCompute.state` over the seat's scorecard rows and
  the ledger's award events, with `xp.toml`'s weights — the same call and the
  same sources the agent-status panel makes, so the two surfaces cannot drift on
  the evidence side. The bar is `xp ÷ xpNext`, the same two numbers the row
  prints.
- **What the XP is not.** The panel adds two live runtime bars (today's oMLX
  requests attributed to the seat, and the own-session tok/s). Those live in
  `Sources/tob/Commands/AgentStatus.swift`, which TobKit cannot call, and the
  scope forbids re-deriving the attribution rule in the dashboard. The card
  therefore counts **evidence only**, and its caption says so:
  `xp from evidence`. A seat earning live runtime XP can read lower here than in
  `tob agent status`. This is the design's one honest gap and it is asked about
  at the scope gate rather than hidden.
- **tok/s.** The newest recorded day of `daily.jsonl`, per model: that day's
  summed `completion_tokens` over that day's summed `generation_seconds` — the
  same rule REQ-dashboard-4 states for a day, applied to one model. Not the
  mean of `generation_tps`, and never `nan`: zero seconds is `0`.
- **Which models get a line.** Every model recorded on the newest day, plus any
  seated character's model that has no row that day, which renders an honest
  `0` instead of disappearing — the party's own models must not vanish from the
  party card on a quiet day. A model that last ran on an older day and is not
  seated is left to the Throughput card, which owns the machine's history. The
  caption names the day, so a `0` on a stale day is readable as a `0`.
- **The seat → model join.** A usage row's model matches a seat when it equals
  the seat's `model`, or equals it after a leading `<provider>/` segment
  (`omlx/Qwen4-35B-A3B-oQ6e-mtp` ↔ `Qwen4-35B-A3B-oQ6e-mtp`). A seat whose
  model is not an oMLX model id (grok's subscription string) matches nothing and
  reads `0`.

## Degradation

Every source is optional, as REQ-dash-2 requires. An empty seats roster is no
card. A missing, empty or unreadable usage history is no card — without a day
there is no "today" for the card to name. An unreadable `xp.toml` is no card
rather than a card computed with weights the operator did not choose. A scorecard
file that cannot be read contributes no rows for that seat; the row's hover title
carries the row count, so a zero is visible as a zero. A ledger that cannot be
read contributes no ledger awards and the caption says the ledger was unreadable
instead of printing a smaller number as if it were complete.

## Legibility rules kept from REQ-dash-4

Every dynamic string goes through `DashboardRenderer.esc`; the day label is the
page's short `MM-dd` with the full date in the hover title; no `nan`/`inf` can
reach the page; the first row's tracks are a class, never an inline
`grid-template-columns`, so the `@media (max-width:900px)` stacking rule keeps
winning below 900px.

## From the change's testing.md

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

## Where these lessons go

- `specs/dashboard/context.md`
