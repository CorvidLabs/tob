---
change: tob-agent-status-renders-character-panels-from-existing-scorecard-and-session-records-per-the-approved-character-layer
artifact: testing
---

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
