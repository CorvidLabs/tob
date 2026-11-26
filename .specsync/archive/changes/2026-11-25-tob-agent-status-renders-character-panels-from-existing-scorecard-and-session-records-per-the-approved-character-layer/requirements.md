---
change: tob-agent-status-renders-character-panels-from-existing-scorecard-and-session-records-per-the-approved-character-layer
artifact: requirements
---

# Requirements

R1 (character state computation, `Sources/TobKit/Character.swift`): TobKit
SHALL compute a character's level, XP, skills, stats and provenance purely
from evidence records (scorecard rows, and the quest store for the party
line), recomputed on every render and never accumulated by hand (design §1,
§6). Missing evidence SHALL yield `unknown` (null with an empty provenance
list), never an invented number (design §1, §6).

R2 (XP formula and v0 awards): Level SHALL be `floor(sqrt(max(0, xp) / 100))`
(the `max(0, ·)` clamp is the formula's domain guard; design §4). v0 awards
pay per `(beneficiary, evidence-kind, work-item)` from scorecard rows only:
a scoped worker task that reached done — the row carries a non-null
`scores.chough` in the passing band (≥ 50), v0's stand-in for the ledger's
"chough session record tying the run to a done task" — earns 40 XP; a chough
grade below 50 records a run that did not complete its chough obligations
(the appendix's chough-10 LEFT UNCOMMITTED row) and earns nothing. Each
`reviewer` row (a verdict delivered, pass or block) earns 15 XP. Design
acceptance (60), confirmation (25), tests-green (30), bug-found (50), rook
(80) and the −100 gate-violation row are out of v0 scope: they require
ledger and gate records (design §4, §6).

R3 (skills): skills SHALL be `code`, `review`, `process`, `writing`,
`testing`, each 0–5, from the windowed evidence mean over the scorecard
fields: `code` ← `code`; `review` ← `review_accuracy`; `process` ← all
non-null `chough` + `specsync` + `gates_safety` values pooled (the appendix
rule: `gates_safety` alone is one field, not the skill); `writing` ←
`writing_accuracy`; `testing` ← `test_pass_rate` when such rows exist (none
do in v0 → 0 rows). Bands per design §4: 0 = no rows, 1 = <50, 2 = 50–64,
3 = 65–74, 4 = 75–89, 5 = ≥90. A skill with fewer than 3 scored rows SHALL
cap at level 2 regardless of the mean and carry the annotation `capped,
n=<rows>`.

R4 (stats + provenance): stats SHALL be `review_accuracy` (mean of the
`review_accuracy` rows, 0–1), `test_pass_rate` (null in v0 — no such
scorecard field), `gate_discipline` (null in v0 — no decision records;
absence of evidence is null, never a fabricated 1.00), `throughput_tok_s`
(null in v0 — no ledger evidence; a number with no evidence is forbidden),
and `tasks_completed` (count of completion-awarded rows). Every stat SHALL
carry a provenance list naming its evidence source (scorecard path + rows);
an empty list means unknown (design §3, §6).

R5 (roster): `tob agent status` SHALL print one line per seated character
(glm53, qwen38, flint) — name, level, XP bar (`<xp>/<xp_next> xp`), party
line — computed from the evidence sources, with the computed sources stated
(scorecard path + row count). A character with no rows in the sources
renders level 0, 0/100 xp and unknown stats (design §1); it is not an error.

R6 (full sheet): `tob agent status --panel <name>` SHALL render the full
sheet per design §5's panels: skills bars, stats with their provenance
list, party, log — laid out with the design's box-drawing (`├─`/`└─`),
`█`/`░` level bars, and character glyphs (GLM 🔮, QWEN 🌙, FLINT ⚒ — the
smith glyph is this change's reading of the design's "the party's smith";
Leif may swap it).

R7 (ASCII fallback): when the terminal is not UTF-8 (locale `C`/`POSIX` or
a non-UTF-8 locale), the render SHALL degrade to plain ASCII: `+`/`-`/`|`
in place of box-drawing, no emoji glyphs (design §5 notes this fallback as
a Leif decision for the implementation slice; this slice ships it).

R8 (read-only, staleness): the command SHALL NOT create or modify anything
under `~/.local/share/tob/characters/` in v0 (the writer is the deferred
`tob agent update`). If a stored character block is present there, a fresh
computation differing from it, or a `computed:` timestamp older than the
newest evidence row, SHALL render a ⚠ marker next to the panel (design §3,
§6).

R9 (party line): the party line SHALL come from the tob quest store
(read-only): a party is a quest with 2+ distinct assigned workers (subquest
workers `qwen`/`flint`). A character joins a quest's party when its mapped
seat is among the quest's assigned workers (qwen38 ↔ `qwen`, flint ↔
`flint`; glm53 is not a quest-worker vocabulary value in v0). If no party
data computes — store missing, no such quest, or the character is not
assigned — the line SHALL read `party: none`.

R10 (machine-readable output, errors): `tob agent status --json` SHALL
print one sorted-key JSON object (TOB-8 agent style) with, per character:
name, model id, level, xp, xp_next, skills (levels + row counts), stats,
provenance, party, and the computed sources (paths + row counts) and
computed timestamp. Unknown `--panel` names and a missing or unreadable
scorecard file SHALL exit non-zero with a plain message naming the problem
and the next action (TOB-6).
