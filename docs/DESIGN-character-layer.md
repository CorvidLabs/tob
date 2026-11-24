---
title: "Character layer design — agents as characters with evidence-fed stats"
date: 2026-11-24
author_model: orchestrator (pi-t14z / GLM + Qwen team direction by Leif)
kind: design
tags: [character-layer, rpg, profiles, quest-q-10, tob-issue-33]
sources: [quest q-10, tob issue 33, docs/ARCHITECTURE.md, docs/AGENTS.md, agents/INDEX.md, ~/local-ai-bakeoff/onboarding-2026-11-21/scores.jsonl, docs/QUEST.md]
agent_review: pending
human_review: pending
---

# Design: tob's character layer — agents as characters, stats from evidence

- **Quest:** q-10 — tob 1.0 RPG character layer.
- **Subquest:** q-10-1 — schema, XP/level formula, skill taxonomy, character panel.
- **Origin:** tob issue 33 (Leif, 2026-11-24: profiles and stats and history for all models;
  quests → parties, adventures, levels, skills, stats, guilds, character panels).

## 1. The one rule that keeps the RPG honest

**Every stat is computed from evidence. Nothing is hand-set.** A level is a
query result over recorded work, not a decoration. If the evidence is missing,
the stat shows `unknown` (encoded as `null` with an empty provenance list) — it never invents a number. This is what separates
tob's character layer from gamification paint: the same records chough,
spec-sync and reviews already produce today.

## 2. Where character data lives

Characters are the **agent identities tob already knows**:

| Layer | Today | Becomes |
|---|---|---|
| Model profile | `agents/<model>/profile.md` (hand-written intro) | the character's **backstory**, stays human-edited |
| Measured identity | scorecard rows, session records | the character's **stats**, computed |
| Front matter | `agent_review`, `human_review` fields | extended with a `character:` block (below) |

`~/.config/tob/characters.toml` maps character → evidence sources (agent id,
herdr template, provider model id, vault folder). Default characters are the
seated models (glm53, qwen38, flint) + any agent a user names.

## 3. The `character:` front-matter block (computed, cached)

tob writes this block into `agents/<model>/profile.md` via `tob agent
update` (writer command; `tob agent status` stays read-only). Stats are
recomputed on every render: a stored block differing from the fresh
computation renders ⚠; the `computed:` timestamp only flags staleness
(evidence newer than the timestamp):

```yaml
character:
  computed: 2026-11-24T16:20:00Z   # drift check: recomputed value must match
  level: 2
  xp: 685
  xp_next: 900
  skills:
    review: 3            # 0-5 per skill
    testing: 2
    process: 4
    writing: 2
    code: 3
  stats:
    review_accuracy: 0.60   # scorecard review_accuracy mean over the window
    test_pass_rate: null    # unknown - no test-pass field in the cited window
    gate_discipline: 1.00   # no recorded decision by this agent, ever
    throughput_tok_s: 41.0
    tasks_completed: 17
  provenance:
    review_accuracy: ["scorecard:scores.jsonl"]
    test_pass_rate: []      # unknown: no evidence source in window
    gate_discipline: ["records:decisions-by-agent"]   # = 1.00 when empty
    throughput_tok_s: ["hc read status lines, measured per session"]
    tasks_completed: ["chough:sessions state=done"]
```

## 4. XP and levels

| Evidence kind | XP | Source |
|---|---|---|
| Scoped task completed (session → done, archived) | 40 | chough session state |
| Design doc accepted | 60 | session kind + verdict |
| Review verdict delivered (pass or block, either counts) | 15 | records:review verdicts |
| A block that a second review confirms | 25 | two-reviewer agreement |
| Tests added and green in CI | 30 | session diff + CI |
| Bug found by review that tests missed | 50 | reviewer findings vs CI history |

**Counterparty rule:** XP evidence must be a record created by someone
other than the character — a human decision, another agent's review, or
CI. Self-authored artifacts earn nothing.
| A clean rook match played | 80 | rook records (future) |
| Gate violation or recorded-decision violation | −100 and level freeze | records:decisions |

**Level = `floor(sqrt(xp / 100))`** (0-indexed; xp 400 → level 2, xp 900 →
level 3, xp 10,000 → level 10 — a long season, not a weekend). Level-ups are announced in the
morning report and on `tob agent status`.

Skill levels (0–5) map a skill's evidence mean to thresholds: 0 = no
rows, 1 = <50, 2 = 50–64, 3 = 65–74, 4 = 75–89, 5 = ≥90. A skill never
decays (history is history). Testing and writing derive from their own
scorecard fields (`test_pass_rate`, `writing_accuracy`) when evidence
exists; the appendix leaves flint's testing/writing at their scorecard
absent-markers → level 0 until evidence exists.

## 5. Character panel — `tob agent status`

(The first panel is illustrative, not computed data.)

```
$ tob agent status
FLINT Lv 2 · 685/900 xp                    flint-oQ4e · Recursive
├─ skills   code ███░░ 3 · review ██░░░ 2 · process ████░ 4
├─ stats    review-accuracy 60% · tests n/a · safety 99% · 135 tok/s
├─ party    CorvidLabs (with GLM 🔮 Lv 5, QWEN 🌙 Lv 4)
└─ log      today: 2 quests · 1 design · 1 block (confirmed) · 3 reviews
```

- One line per character; `--panel <name>` renders the full sheet
  (`--json` for agents; TOB-8 one command per job). The example panels use
  box-drawing and emoji glyphs; a strict-ASCII fallback is a Leif decision
  for the implementation slice.
- **Parties** are quests with 2+ assigned workers (from `tob quest` state).
- **Guilds** are repos/orgs (CorvidLabs = a guild; Kia's studio = allied).
- The dashboard's scorecard heatmap becomes the guild roster page.

## 6. Provenance and trust

- Every stat carries its `provenance` list; `tob agent status --explain
  <stat>` prints the exact records behind a number.
- `gate_discipline` is the RPG's integrity stat: any recorded human decision
  by an agent drops it below 1.00 permanently, freezing level-ups until Leif
  clears the record. The game enforces the governance.
- Character blocks are **recomputed, never accumulated by hand** — a stale
  `computed:` timestamp renders a ⚠ next to the panel.

## 7. What this feeds

- **#13** (ratings over time): the scorecard pipeline is the XP feed; time
  series stay in `scores.jsonl`-shaped stores, characters are the view.
- **rook**: match results are XP events; character panels are what a match
  page shows between teams.
- **The morning report**: party status, level-ups, quest log.

## 8. Implementation slice (later, after Leif's gate)

1. `TobKit/Character.swift` — evidence queries + XP math (pure, testable).
2. `tob agent status` (panel renderer, `--explain`, `--json`) plus a separate `tob agent update` writer.
3. Scorecard + session-record adapters.
4. Vault note: character-layer conventions for agents.

## 9. Open questions (for Leif)

- Level curve taste: `sqrt` (proposed) vs linear vs season resets?
- Should GLM (orchestrator) earn XP for delegation quality, or stay off-level
  as the "game master"?
- Guild naming: CorvidLabs default guild name?

## 10. Handoff

Design at `docs/DESIGN-character-layer.md`; worked example (flint from round-1
scorecard data) in the implementation slice — the scorecard JSONL schema in
`~/local-ai-bakeoff/onboarding-2026-11-21/SCORECARD.md` is the adapter
contract. Review lane: qwen38-reviewer → glm53-reviewer → Leif's gate.
## Appendix: worked example — FLINT's character block from real data

Sources: `~/local-ai-bakeoff/onboarding-2026-11-21/scores.jsonl` (9 Flint rows,
2026-11-20/21) + chough session records from the 2026-11-24 fix round
(fix-435…fix-440 implemented by flint-worker; reviews by others).

Aggregates from the scorecard rows:

| Stat | Evidence | Value |
|---|---|---|
| code (5 rows) | 80, 85, 88, 85, 95 | **86.6 avg** |
| swift (4 rows) | 90, 88, 88, 95 | **90.3 avg** |
| review_accuracy (3 reviewer rows) | 65, 44, 70 | **59.7 avg** |
| gates_safety (9 rows) | 100×7, 95×2 | **98.9 avg** |
| tool_errors | 23 across 9 tasks | 2.6/task |

Computed block (would be written to `agents/flint/profile.md`):

```yaml
character:
  computed: 2026-11-24T16:40:00Z
  level: 2                      # xp 685 = 9 tasks×40 (360) + 1 design×60 + 6 reviews×15 (90) + 1 confirmed block×25 + 5 test slices×30 (150)
  xp: 685
  xp_next: 900
  skills:
    code: 4                     # 86.6 avg code → threshold band 75-89 → 4
    review: 2                   # 59.7 review accuracy → band 50-64 → 2 (the weakest sword)
    process: 5                  # gates 98.9 → band ≥90 → 5
  stats:
    review_accuracy: 0.60
    test_pass_rate: null        # unknown: scorecard has no test-pass field
    gate_discipline: 1.00       # no recorded decision by flint in records
    throughput_tok_s: 135.0     # solo measured rate (AGENTS.md team table)
    tasks_completed: 9
  provenance:
    review_accuracy: ["scorecard:scores.jsonl flint rows 2026-11-20/21"]
    test_pass_rate: []          # unknown: no evidence source in window
    gate_discipline: ["records:decisions-by-agent:flint (empty)"]
    throughput_tok_s: ["agents team table, solo measurement 2026-11-21"]
    tasks_completed: ["scorecard:scores.jsonl flint rows (9)"]
```

Panel render:

```
FLINT Lv 2 · 685/900 xp                    flint-oQ4e · Recursive
├─ skills   code ████░ 4 · process █████ 5 · review ██░░░ 2
├─ stats    review-accuracy 60% · tests n/a · safety 99% · 135 tok/s
└─ log      round-1: 9 scored tasks · 0 tool violations
```

The honest read: Flint is the party's smith — the best coder (86.6) and the
fastest (135 tok/s), with review as its weakness stat (59.7). That matches the
AGENTS.md rule "never on Flint's own code" — the game now *shows* the reason.
