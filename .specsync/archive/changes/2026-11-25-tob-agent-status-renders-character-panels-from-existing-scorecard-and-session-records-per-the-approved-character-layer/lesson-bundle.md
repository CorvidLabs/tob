# Lesson bundle: tob-agent-status-renders-character-panels-from-existing-scorecard-and-session-records-per-the-approved-character-layer

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Tob-agent-status-renders-character-panels-from-existing-scorecard-and-session-records-per-the-approved-character-layer-design
- **Kind**: Feature
- **Specs**: core
- **Paths**: Sources/TobKit/Character.swift, Sources/tob/Tob.swift, Tests/TobKitTests/CharacterTests.swift, docs/DESIGN-character-layer.md, specs/core/core.spec.md
- **Acceptance**: tob agent status renders one line per character (name, level, xp bar, party) computed from the real scorecard/session evidence; --panel <name> renders the full sheet (skills bars, stats with provenance, party, log) per the approved character-layer design section 5; --json for agents; ASCII fallback when the terminal is not UTF-8; recomputed from evidence with a stale-computed warning, never hand-accumulated; swift build and swift test all green with real-path tests over the real scorecard file

## Evidence

- Verification commit: `f557233fa367a83ddd5e94f80002540ed2e38cca`
- Base commit: `4f2dfd76e7467ee80cf91269dd49c39b3c554d4c`
- Verified by: `specsync check --spec core`

## From the change's context.md

# Context

Quest q-18, the first implementation slice of the approved character layer:
`docs/DESIGN-character-layer.md` (Leif's design gate 2026-11-24, "I approve",
pi chat; council delta rounds 1–9 baked in; origin quest q-10 / tob issue 33).
The command is `tob agent status` — the character panel of design §5. The one
rule it implements: every stat is computed from evidence, nothing is hand-set
(design §1); a missing piece of evidence renders `unknown`, never an invented
number.

v0 computes **read-only from existing data only**:

- the scorecard evidence at `~/Development/_tob/docs/evidence/flint-scores.jsonl`
  (the 9 real Flint rows, 2026-11-20/21, identical to the committed extract
  `docs/evidence/flint-scores.jsonl`) — the evidence behind the design
  appendix's worked example, which is the acceptance reference: Flint at
  level 0, 85 XP (1 completion × 40 + 3 review verdicts × 15), skills
  code 4 / review 2 / process 4 / writing 2 (capped, n=2);
- the tob quest store (`TOB_QUESTS`, default `~/.tob/quests`) for the party
  line: a party is a quest with 2+ assigned workers (design §5).

Out of v0 by design: the evidence ledger (design §6 — it does not exist yet),
writes to `~/.local/share/tob/characters/` (the separate `tob agent update`
writer), `--explain`, design/confirmation/test-green/bug-found/rook awards and
the −100 gate-violation row (they need ledger/gate records), live harness
state, and guilds. The panel works offline (design §5): character history is
independent of any running harness.

Constraints: TOB-1 (readable at a glance), TOB-2 (stable non-interactive
output, never an interactive prompt), TOB-6 (plain non-zero failures),
TOB-7 (Swift first), TOB-8 (one command per job; `--json` allowed for
agents), TOB-9 (tests exercise the real path — the real computation over the
real scorecard file). Never print a secret (TOB-4): the scorecard's
`evidence` field is a redaction note, and no key material is read.

## From the change's testing.md

# Testing

## Unit — pure computation (fixture rows mirroring the real schema)

- Tolerant decoding: rows with null/absent score fields and with unknown
  extra fields decode; the committed extract's shape and the full bakeoff
  shape both parse (old input keeps computing).
- Level formula: `floor(sqrt(max(0, xp) / 100))` at 0, 85, 400, 900, 10000,
  and a negative xp (clamp, no NaN).
- Awards: reviewer rows pay 15 each (pass or block — the row's score value
  does not gate the award); a worker row pays 40 only with non-null
  `scores.chough` ≥ 50; chough-10 and chough-null worker rows pay 0
  (the appendix's LEFT UNCOMMITTED row); one award per
  (beneficiary, evidence-kind, work-item).
- Skill bands at every boundary: 49→1, 50→2, 64→2, 65→3, 74→3, 75→4, 89→4,
  90→5; 0 rows → 0.
- <3-row cap: a single 95 caps at 2 with `capped, n=1`; the appendix's
  writing 92/88 → mean 90 caps at 2 (pending the third row).
- Process skill pools chough + specsync + gates_safety values (the
  appendix's 14 values → mean 76.4 → level 4).
- Stats: review_accuracy = mean/100; test_pass_rate, gate_discipline,
  throughput_tok_s null with empty provenance; tasks_completed counts
  completion-awarded rows.
- No-evidence character: level 0, xp 0, every skill 0, every stat null with
  empty provenance (design §1).

## Real path (TOB-9) — real computation on the real file

- The computation runs on `~/Development/_tob/docs/evidence/flint-scores.jsonl`
  (the real rows; the committed extract is byte-identical) and reproduces the
  approved design appendix exactly: Flint level 0, xp 85 (1 completion × 40
  + 3 reviews × 15), xp_next 100, skills code 4 / review 2 / process 4 /
  writing 2 (capped, n=2), review_accuracy 0.60, tasks_completed 1, and
  test_pass_rate / gate_discipline / throughput_tok_s null with empty
  provenance; sources state the scorecard path and 9 rows.
- The `agent status` handler is invoked the way the CLI really calls it
  (real handler + real file; no RPC/mock-server rig), asserting roster line
  `FLINT … Lv 0 · 85/100 xp`, the `--panel flint` sheet contents (skill
  bars, provenance list under stats, party line, log), and `--json` decoding
  with a strict JSON decoder to the per-character structure including
  sources.

## Party (temp quest store)

- A temporary `TOB_QUESTS` with a quest carrying `qwen` + `flint` subquest
  workers: both characters' lines name that party; glm53's line reads
  `party: none`; a single-worker quest is no party; an empty store → every
  line `party: none` (command still exits 0).

## Render modes

- ASCII fallback: forcing the non-UTF-8 mode makes the full output contain
  no non-ASCII bytes and keeps the same data (levels, bars as `#`/`.`-style
  ASCII, `+`/`-`/`|` edges).
- Staleness: a stored block at a temp `~/.local/share/tob/characters/`-shaped
  path that differs from the fresh computation, or whose `computed:`
  timestamp is older than the newest evidence row, renders ⚠; a matching
  block does not. No file under that path is created or modified by any
  render (test asserts directory state before/after).

## Error paths (TOB-6)

- `--panel nobody` exits non-zero with a plain message naming the known
  names.
- A missing scorecard path exits non-zero naming the path and
  `--scorecard`.
- All of the above hold with `--json` as well.

## Gate

- `swift build` and `swift test` all green before any human gate (the repo
  has no separate fmt/lint tasks; `fledge run build` is the build check).

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-core-26 | `Tests/TobKitTests/CharacterTests.swift` — real-path test over `~/Development/_tob/docs/evidence/flint-scores.jsonl` reproduces the design appendix exactly (Lv 0, xp 85, xp_next 100, code 4 / review 2 / process 4 / writing 2 capped n=2, review_accuracy 0.60, tasks_completed 1, null stats with empty provenance, sources path + 9 rows); unit tests cover the max(0,·) clamp, every skill-band boundary, the <3-row cap (single 95 → 2), the pooled process mean, and tolerant decoding (null/absent/extra fields). 18 tests green in the full suite (157 total). |
| REQ-core-27 | Real handler run on the real file: `tob agent status` roster shows FLINT Lv 0 · 85/100 xp with the computed-sources line; `--panel flint` renders the full sheet (box-drawing, █/░ bars, skills, stats + provenance, party, log); `--json` prints the sorted-key object (name, model id, level, xp, xp_next, skills, stats, provenance, party, sources, computedAt); `--ascii` render asserts ASCII-only bytes; `--panel nosuchname` exits 1 with the plain message naming known panels; no writes under `~/.local/share/tob/characters/` (read-only loader verified in source and tests). |

## Where these lessons go

- `specs/core/context.md`
