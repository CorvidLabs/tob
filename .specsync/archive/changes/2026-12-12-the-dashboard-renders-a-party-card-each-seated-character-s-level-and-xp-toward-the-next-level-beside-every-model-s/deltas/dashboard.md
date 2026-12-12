# dashboard delta

Quest q-13-4 (q18). The agent-status panel already knows the party — which
seats are seated, what level each has reached, how much XP the next level needs,
and what each model is generating — and the dashboard page, which is the
operator's at-a-glance surface, shows none of it. The usage history
(`tob omlx usage`, REQ-omlx-10) already records one row per (day, model), which
q-13-2 turned into the Throughput card; the per-model rate for the newest day is
in the same rows and is not on the page either. This delta adds a Party card
beside it.

**Why this is one new requirement and not a modification of REQ-dash-2 and
REQ-dash-4.** A delta in this module may only name requirements of the shape
`REQ-dashboard-<number>` (SpecSync's delta check refuses `REQ-dash-2`, the legacy
ID family this module's older requirements carry), so the legacy requirements'
text cannot be re-issued here. REQ-dashboard-5 therefore owns both ends of the
new feature — the collected sources and the rendered card — and states that it
extends REQ-dash-2's source list and REQ-dash-4's card list without changing any
clause of either. Nothing in `specs/dashboard/requirements.md` is edited by hand.

**One decision is raised for the human at the scope gate rather than settled
here, and is named in the change's `design.md` and `plan.md`:** the card's level
is computed from the evidence the panel reads (scorecards, ledger, `xp.toml`)
through the panel's own `CharacterCompute.state`, without the panel's two live
runtime bars, because those are computed in the `tob` executable target which
TobKit cannot call and re-deriving their attribution in the dashboard is out of
scope. On a machine where a seat is generating, the page can therefore show a
lower level than `tob agent status`. The card says what it counts. Closing the
gap needs the panel's runtime attribution moved into TobKit: a second change and
a second approval.

## Added

### REQUIREMENT REQ-dashboard-5

**The dashboard SHALL render a "Party" card from the seated roster and the daily
usage history (`tob omlx usage`, REQ-omlx-10): one row per seated character
carrying that character's name, level and XP toward the next level, and one line
per model carrying that model's generation tok/s on the newest recorded day.**
This requirement extends the page's collected sources (REQ-dash-2) and the
page's card list (REQ-dash-4); it changes no clause of either.

**Collection.** The collect pass SHALL read the seated roster through the same
reader `tob agent status` uses (`SeatsConfig.seats`, `TOB_SEATS` overriding the
config file), and SHALL compute each seated character's level and XP through the
same `CharacterCompute.state` call the panel makes, over the same sources: the
character's scorecard rows (`<workspace>/docs/evidence/<seat>-scores.jsonl`,
plus the files the operator's `[names]` map resolves to that seat, read through
`XpSourcesConfig.resolveName` and never rewritten), the evidence ledger's award
events, and the operator's `xp.toml` weights. The card SHALL NOT re-derive the
level curve, the award values or the weights: a second implementation of any of
them is a defect, however close it reads. Every source is optional (REQ-dash-2):
a scorecard file that cannot be read contributes no rows for that seat, and a
ledger that cannot be read contributes no ledger awards and is reported as
unreadable rather than silently paid as zero. An `xp.toml` that cannot be read
SHALL yield no card rather than a card computed with weights the operator did
not choose. The read happens in the same collect pass and adds no network call.

**The card's numbers.** A character's level and XP SHALL be the values
`CharacterCompute.state` returns for that character over those sources, and the
XP progress SHALL be printed as the total against the XP the next level needs.
A model's generation tok/s on the newest recorded day SHALL be that day's summed
`completion_tokens` for that model divided by that day's summed
`generation_seconds` — the rule REQ-dashboard-4 states for a day, applied to one
model, and never the mean of the recorded `generation_tps` values. A model with
no generation seconds SHALL render `0` tok/s, never `nan` or `inf`. A seated
character whose model has no row on the newest recorded day SHALL render an
honest `0` rather than dropping out of the card or borrowing an older day's
rate. A seat whose model is not an oMLX model id joins nothing and reads `0`.

**The card.** The card SHALL render after the Throughput card, in the page's
first row, and SHALL show one row per seated character with the character's
name, a level badge and the XP total against the next level, then one line per
model recorded on the newest day with that model's token count and tok/s. The
day SHALL be named on the card in the page's short `MM-dd` form, with the full
date and the row counts in hover titles. Every number SHALL be text; nothing
SHALL be conveyed by color alone; every dynamic string SHALL go through the
page's escaper. The card SHALL add no new page asset and no script: it reuses
the page's existing inline CSS vocabulary, and the first row's grid tracks SHALL
be requested with a class and never with an inline `grid-template-columns`, so
the `@media (max-width:900px)` stacking rule keeps winning on a narrow window.

**Absence.** With no seated character, or with a usage history that is missing,
empty or holds no readable row, the card SHALL be absent from the page — not
empty, and never an error; the page SHALL still build from `<!doctype html>`.

Acceptance Criteria:
- With a seats roster and a usage history present, the rendered page carries one Party card after the Throughput card, with one row per seated character.
- Each row's level, XP total and next-level XP equal `CharacterCompute.state` over the same fixtures, and the level equals `CharacterMath.level(forXp:base:)` for that XP.
- A scorecard award and a ledger award each reach the card's XP through the panel's own math; an unreadable ledger is reported unreadable instead of being paid as zero.
- Each model line carries that model's tok/s on the newest recorded day, pinned against a fixture where the mean of the recorded `generation_tps` values gives a different number.
- A model with zero generation seconds, and a seated model with no row on the newest day, each render `0`; no rendered page contains `nan` or `inf`.
- An empty seats roster and a missing, empty or unreadable usage history each render no card, and the page still renders from `<!doctype html>`.
- The rendered page carries no inline `grid-template-columns`, the stylesheet carries the five-track rule, and the `@media (max-width:900px)` block stacks the five-track row.
- The empty-snapshot pin passes unchanged. The one pre-existing pin that changes is the throughput card's media-rule assertion, which now names `.r1.r5` beside `.r1.r4` because the stylesheet's stacking rule gained the new selector; no other pre-existing pin or card is touched.
