---
change: the-dashboard-renders-a-party-card-each-seated-character-s-level-and-xp-toward-the-next-level-beside-every-model-s
artifact: design
---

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
