---
change: the-dashboard-renders-a-party-card-each-seated-character-s-level-and-xp-toward-the-next-level-beside-every-model-s
artifact: requirements
---

# Requirements

REQ-dashboard-5 (new, full text in `deltas/dashboard.md`): the dashboard SHALL
render a "Party" card — one row per seated character (name, level, XP toward
the next level) beside one line per model (that model's generation tok/s on the
newest recorded day of the usage history).

The card's XP is **the panel's XP minus the live runtime bars**. The panel adds
two runtime contributions to the evidence total (today's oMLX requests
attributed per seat, and the own-session tok/s); both are computed in
`Sources/tob/Commands/AgentStatus.swift`, which TobKit cannot call, and the
dispatch forbids re-deriving them a second time in the dashboard. The card
therefore calls the same `CharacterCompute.state` over the same scorecard,
ledger and `xp.toml` sources with no runtime, and says so in its caption and
hover titles. A seat that is earning live runtime XP can therefore read lower on
the page than in `tob agent status`. **That gap is raised at the scope gate, not
buried**: closing it means moving the panel's runtime attribution into TobKit,
which is a second change and a second approval.

The requirement owns both ends of the feature, like REQ-dashboard-4: the
collected sources and the rendered card. It extends the page's collected sources
(REQ-dash-2) and its card list (REQ-dash-4) without changing a clause of either,
because a delta in this module may only name `REQ-dashboard-<number>`; nothing
in `specs/dashboard/requirements.md` is edited by hand.

Nothing else changes: the seats config and its reader, the scorecard and ledger
readers, `CharacterCompute`'s math, `tob agent status`, `tob omlx usage` and its
row schema, the other cards, and every command's behaviour keep their current
text and behaviour. No secret reaches the page (TOB-4); no new network call, no
new page asset and no script (TOB-5, REQ-dash-4's self-contained page).

Acceptance Criteria:
- With a seats roster and a usage history present, the rendered page carries one
  Party card after the Throughput card, with one row per seated character.
- Each row carries the character's name, a level badge and the XP total against
  the XP the next level needs, and those three numbers equal
  `CharacterCompute.state` over the same fixtures, with the level equal to
  `CharacterMath.level(forXp:base:)` for that XP.
- Each model line carries that model's generation tok/s on the newest recorded
  day — that day's summed tokens over that day's summed generation seconds — and
  an honest `0` for a seated model with no row that day, never `nan` or `inf`.
- An empty seats roster renders no card; a missing, empty or wholly unreadable
  usage history renders no card; in both cases the page still builds from
  `<!doctype html>`.
- The card adds no inline `grid-template-columns`, the stylesheet carries the
  five-track rule, and the `@media (max-width:900px)` block stacks it.
- Every number is text, every row carries a hover title, and nothing is
  conveyed by color alone.
