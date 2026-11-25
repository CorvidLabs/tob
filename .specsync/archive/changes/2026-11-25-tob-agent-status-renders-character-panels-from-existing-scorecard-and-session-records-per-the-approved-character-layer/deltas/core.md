# Delta — core

Quest q-18, slice 1 (v0) of the approved character layer
(`docs/DESIGN-character-layer.md`, Leif's design gate 2026-11-24 "I approve"):
the `tob agent status` character panel — per-character level/XP/skills/stats
computed read-only from the scorecard evidence and the quest store, rendered
per design §5 with an ASCII fallback, `--json` for agents, and the computed
sources stated. No ledger, no writes to the character state store, no live
harness state in v0.

## Modified

### REQUIREMENT REQ-core-1

`tob` SHALL be a Swift 6 executable named `tob`, version `0.3.1`, whose
subcommands are exactly: `env`, `projects`, `status`, `doctor`, `vault`,
`state`, `log`, `context`, `quest`, `guide`, `image`, `voice`, `hc`, `omlx`,
`dashboard`, `agent`. Satisfies TOB-1 (readable help) and TOB-7 (Swift first).

Acceptance Criteria:
- `tob --version` prints `0.3.1` (set in `CommandConfiguration`,
  `Sources/tob/Tob.swift`).
- `tob --help` prints the abstract and one line per subcommand, each with its
  own `--help`.
- The top-level discussion states that `tob hc` forwards to Herdr Core and
  that `chough`, `specsync`, and `hi` are not forwarded.

## Added

### REQUIREMENT REQ-core-26

tob SHALL compute character state in `Sources/TobKit/Character.swift` purely
from evidence, recomputed on every render and never accumulated by hand
(design §1, §6): a character's level SHALL be `floor(sqrt(max(0, xp) / 100))`,
and v0 awards SHALL pay per (beneficiary, evidence-kind, work-item) from
scorecard rows — a worker row whose `scores.chough` is non-null and ≥ 50 (a
run that reached done; v0's stand-in for the ledger's chough-session-record
tie, under which the design appendix's chough-10 LEFT UNCOMMITTED row earns
nothing) earns 40 XP, and each `reviewer` row (a verdict delivered, pass or
block) earns 15 XP. Skills `code`, `review`, `process`, `writing`, `testing`
SHALL be 0–5 from the windowed evidence mean over the scorecard fields
(`code`; `review_accuracy`; pooled non-null `chough` + `specsync` +
`gates_safety`; `writing_accuracy`; `test_pass_rate` when such rows exist)
using the bands 0 = no rows, 1 = <50, 2 = 50–64, 3 = 65–74, 4 = 75–89,
5 = ≥90, and a skill with fewer than 3 scored rows SHALL cap at level 2
with a `capped, n=<rows>` annotation. Stats `review_accuracy` (mean of the
`review_accuracy` rows, 0–1), `test_pass_rate`, `gate_discipline`,
`throughput_tok_s` (all null in v0 — absence of evidence is null, never an
invented number, design §1) and `tasks_completed` (count of
completion-awarded rows) SHALL each carry a provenance list (scorecard path +
rows); an empty list means unknown. Satisfies TOB-9.

Acceptance Criteria:
- A real-path test computes over the real scorecard file
  (`~/Development/_tob/docs/evidence/flint-scores.jsonl`) and reproduces the
  approved design appendix exactly: Flint level 0, xp 85 (1 completion × 40 +
  3 review verdicts × 15), xp_next 100, skills code 4 / review 2 / process 4 /
  writing 2 (capped, n=2), review_accuracy 0.60, tasks_completed 1, and
  test_pass_rate / gate_discipline / throughput_tok_s null with empty
  provenance; sources state the scorecard path and 9 rows.
- Unit tests cover the level formula's `max(0, ·)` clamp, every skill-band
  boundary, the <3-row cap (a single 95 caps at 2), the pooled process mean,
  and tolerant decoding of rows with null or extra score fields.

### REQUIREMENT REQ-core-27

`tob agent status` SHALL render the character panel: one line per seated
character (glm53, qwen38, flint) with name, level, XP bar
(`<xp>/<xp_next> xp`) and party line, stating the computed sources
(scorecard path + row count); a character with no evidence rows renders
level 0 and unknown stats and is not an error. `--panel <name>` SHALL
render the full sheet per design §5: skills bars, stats with their
provenance list, party, log — with the design's box-drawing (`├─`/`└─`),
`█`/`░` bars, and character glyphs (GLM 🔮, QWEN 🌙, FLINT ⚒). When the
terminal is not UTF-8, the render SHALL degrade to plain ASCII (`+`/`-`/`|`,
no emoji). The command SHALL state its computed sources and SHALL be
read-only: it SHALL NOT create or modify anything under
`~/.local/share/tob/characters/` in v0, and a stored block that differs from
the fresh computation or carries a `computed:` timestamp older than the
newest evidence row SHALL render a ⚠ marker next to the panel. The party
line SHALL come from the tob quest store (read-only): a party is a quest
with 2+ distinct assigned workers (subquest workers `qwen`/`flint`), and a
character joins a party when its mapped seat (qwen38 ↔ `qwen`, flint ↔
`flint`) is among that quest's assigned workers; if no party data computes
the line SHALL read `party: none`. `--json` SHALL print one sorted-key JSON
object with, per character: name, model id, level, xp, xp_next, skills with
row counts, stats, provenance, party, sources (paths + row counts), and the
computed timestamp. An unknown `--panel` name and a missing or unreadable
scorecard file SHALL exit non-zero with a plain message naming the problem
and the next action. Satisfies TOB-1, TOB-2, TOB-6, and TOB-8.

Acceptance Criteria:
- The roster on the real data shows FLINT at Lv 0 with `85/100 xp`, and the
  output names the scorecard path and its 9 rows as the computed source.
- `--panel flint` shows the skill bars (code 4, process 4, review 2,
  writing 2 with the capped annotation) and the provenance list under the
  stats, plus the party line and a log line.
- Under a non-UTF-8 locale the output contains no non-ASCII bytes.
- `--json` decodes with a strict JSON decoder to the per-character structure
  including sources; unknown `--panel` names and a missing scorecard file
  exit non-zero with a plain message.
- A run creates and modifies no file under `~/.local/share/tob/characters/`
  (test asserts directory state before and after).
