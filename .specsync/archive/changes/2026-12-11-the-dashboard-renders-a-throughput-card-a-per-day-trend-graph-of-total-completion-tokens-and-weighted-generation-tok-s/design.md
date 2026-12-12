---
change: the-dashboard-renders-a-throughput-card-a-per-day-trend-graph-of-total-completion-tokens-and-weighted-generation-tok-s
artifact: design
---

# Design

The page already owns its visual language (inline CSS, one hue, SVG charts,
`icon + label` never color alone), so this card introduces no new pattern: it is
one more card built from the same pieces. What is decided here is the layout and
what each number means.

## Where it sits

After the "oMLX today" card, which already owns "output tokens today" and
"average generation speed today". The new card is the same two questions asked
over days instead of over today, so a reader meets them in that order.

```
┌ Throughput            per day ─────────────────────────────┐
│ Completion tokens per day (thousands)                      │
│   12-10 ▇▇▇▇▇▇▇                 412K                       │
│   12-11 ▇▇▇▇▇▇▇▇▇               674K                       │
│                                                            │
│ Weighted generation speed (tok/s)                          │
│   12-10 ▇▇▇▇▇                     51                       │
│   12-11 ▇▇▇▇▇▇▇▇                  73                       │
│                                                            │
│ 2 days · tok/s = that day's tokens ÷ its generation        │
│ seconds, across every model that ran                       │
└────────────────────────────────────────────────────────────┘
   hover a point: "2026-12-11 · 674K tokens · 73 tok/s · 3 models"
```

One recorded day: the same two captions with the number and its date, no graph —
a lone dot on an axis is not a trend, and the number is what a reader wants on
day one. No days: the card is not in the page at all.

## The two series

- **Tokens** — the day's summed `completion_tokens`, printed in thousands like
  the existing "Output tokens today" chart, so the two cards read the same.
- **Speed** — the day's summed tokens over the day's summed `generation_seconds`.
  The caption states the rule in words, because the number is a weighted average
  and a reader who assumes a mean of per-model tok/s will misread it. The hover
  title carries the model count, so a day made of one intern run is visible as
  such instead of looking like a slow orchestrator.

## Legibility rules kept from REQ-dash-4

Every number is text next to its label; nothing is conveyed by color alone; all
dynamic text goes through `DashboardRenderer.esc`; the date labels are the short
`MM-dd` form with the full date in the hover title; no `nan`/`inf` can reach the
page (zero generation seconds renders `0`).

## Open for the human, not decided here

Two product choices are carried in `plan.md` and asked at the scope gate rather
than settled by the implementer: **whose models count** (every recorded model on
the machine, vs the seated roster only) and **the window** (newest 14 recorded
days). Both are one-line changes once Leif answers; neither is guessed here.
