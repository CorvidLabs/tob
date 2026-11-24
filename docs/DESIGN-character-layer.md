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

**Illustrative panel.** The block below is the *generic illustrative panel* —
the shape of a computed character block, not any one character's computed
numbers; the Flint-specific worked example computed from real scorecard data
is the appendix.

For **installed users**, computed character state lives in a user-owned data
location such as `~/.local/share/tob/characters/`; **computed blocks are not
written into the tracked `agents/<model>/profile.md`** (that move is deferred).
`tob agent update` remains the writer command and `tob agent status` stays
read-only.

Stats are recomputed on every render: a stored block differing from the fresh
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

For 1.0, XP is **display-only**. It is a read-only view over the evidence
ledger; it is never an input to dispatch, prompts, ranking or any decision
about what a character is asked to do next.

### The award — one award per (beneficiary, evidence-kind, work-item)

| Evidence kind | XP | Source (always a ledger record; `evidence` links the underlying artifact) |
|---|---|---|
| Scoped task completed (session → done, archived) | 40 | ledger ← chough session record |
| Design doc accepted | 60 | ledger ← human gate verdict |
| Review verdict delivered (pass or block, either counts) | 15 | ledger ← the review's session outcome |
| A block independently dispositioned (§5 counterparty rule) | 25 | ledger ← disposition record |
| Tests added and green in CI | 30 | ledger ← CI check run |
| Bug found by review that tests missed | 50 | ledger ← CI history vs reviewer findings |
| A clean rook match played | 80 | ledger ← rook record (future) |
| Gate violation or recorded-decision violation | −100 and level freeze | ledger ← the decision record |

**Counterparty rule** (kept in this section on purpose, so the −100 row above
renders in the table): XP evidence must be a record created by someone other
than the character — a human decision, another agent's review, or CI. Self-authored
artifacts earn nothing. The rule cites **ledger authorship**, not git
identity: all agents on a machine share one user and git identity and the
stores are agent-writable, so only a tob-witnessed append-only ledger at the
harness boundary can carry authorship.

**One award per `(beneficiary, evidence-kind, work-item)`.** A work item that
clears several evidence kinds earns several awards, one row each; nothing
double-counts.

**Confirmation XP** (the confirmed block, 25) is paid only on **independent
disposition** (Astra delta residual A5): a disposition by a party who took no
part in the exchange being confirmed — B confirming A's block is that
exchange itself, not a disposition of it, and earns B nothing. The qualifying
disposition is verification of the linked fix (tests green, gate closed) or a
third party's check of the block's claim. Two reviewers agreeing with each
other is one event with one award key, paid once, to neither.

**Level = `floor(sqrt(max(0, xp) / 100))`** (0-indexed; xp 400 → level 2, xp 900 →
level 3, xp 10,000 → level 10 — a long season, not a weekend). The `max(0, …)`
clamp fixes the NaN trap: the raw `floor(sqrt(xp / 100))` evaluates `Int(NaN)`
when a −100 gate-violation row reaches the level query.

**Levels are monotonic; displayed stats are windowed.** Monotonicity is
structural, not decorative: an XP deduction floors at the **current level's
threshold** — a −100 penalty takes XP down to `level² × 100` at most, never
below, and freezes level-ups until the violating record is cleared. Worked
case (Astra delta residual A5): a level-2 character at 400 XP takes the −100
row → deduct to 300 → `floor(sqrt(300/100))` = 1 → the rule
`level = max(previous_level, computed)` holds it at **level 2**, showing
300/900 toward level 3. The formula never drives a level down; only the
displayed stats roll.

**Skill levels (0–5)** map a skill's evidence mean to bands: 0 = no rows, 1 = <50,
2 = 50–64, 3 = 65–74, 4 = 75–89, 5 = ≥90. A skill only reaches its band through the
windowed evidence mean over **at least 3 scored rows**; with fewer, the skill caps
at level 2 regardless of the mean (Fable delta residual F9: a single 95 must not
make a 5 — the appendix's two-row writing 5 is therefore shown **capped at 2,
pending its third row**). Testing and writing derive from their own
scorecard fields (`test_pass_rate`, `writing_accuracy`) when evidence exists.

Level-ups are announced in the morning report and on `tob agent status`.

## 5. Character panel — `tob agent status`

(The panels here are illustrative, not computed data.)

```
$ tob agent status
FLINT Lv 1 · 380/400 xp                    flint-oQ4e · Recursive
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

For **installed users**, the panel reads computed character state from a
user-owned data location such as `~/.local/share/tob/characters/`; computed
blocks are not written into the tracked `profile.md` (deferred). `tob agent
status` works **offline**: character history is independent of live harness
availability, so the panel renders from stored history even with no harness
running.

## 6. Provenance and trust

- Every stat carries its `provenance` list; `tob agent status --explain
  <stat>` prints the exact records behind a number.
- `gate_discipline` is the RPG's integrity stat: any recorded human decision
  by an agent drops it below 1.00 permanently, freezing level-ups until Leif
  clears the record. The game enforces the governance.
- Character blocks are **recomputed, never accumulated by hand** — a stale
  `computed:` timestamp renders a ⚠ next to the panel.

### Evidence sources (F8)

Every stat's evidence comes from one of, and only one of:

1. a **tob-witnessed append-only ledger** at the harness boundary;
2. **GitHub CI** (a check run / workflow result);
3. a **human gate** (a recorded human decision).

**The ledger, specified** (Fable delta residual F8 — it had a rule but no
shape):

- **Location:** `~/.local/share/tob/ledger/events.jsonl` (user-level, outside
  every repo and every agent-writable store). One JSON object per line.
- **Record shape:**
  `{seq, ts, actor, kind, claim, evidence, witness, prev_hash}` — `seq` is
  the ledger-assigned monotonic number; `actor` is the seat (agent runtime +
  model) the event is attributed to; `kind` is one of the award/evidence
  kinds (§5); `claim` is what happened; `evidence` links the underlying
  record (a chough session id, a CI run URL, a gate id); `witness` is tob
  itself (the writing process, with its own signature line in the file
  header); `prev_hash` chains each record to the previous one.
- **Integrity rule:** only tob writes the ledger (agents have no code path to
  it); each record hashes the previous one, so any edit or deletion after the
  fact breaks the chain and the panel renders ⚠ unverified; `tob ledger
  verify` walks the chain and reports the first break. The ledger is the
  **only** source for award provenance — the award table's `records:…`
  citations mean "a ledger record whose `evidence` links that record", never
  a store an agent can write (Astra delta residual A6).

All agents on a machine share one user and git identity and the agent stores
are agent-writable, so neither git identity nor store writability attributes
evidence to an author; the counterparty rule therefore cites **ledger
authorship**, not git identity (see §4).

### Computed state location (A8)

For installed users, computed character state lives in a user-owned data
location such as `~/.local/share/tob/characters/`; computed blocks are not
written into the tracked `profile.md` (deferred). `tob agent status` works
offline: history is independent of live harness availability.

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

### Honest recompute of the skill means

| Skill | Evidence | Mean | Band | Level |
|---|---|---|---|---|
| writing | Flint writing grades **92, 88** | **90** (n=2) | ≥90 but n<3 | **2 (capped, pending 3rd row)** |
| code | Flint code rows **80, 85, 88, 85, 95** | **86.6** | 75–89 | **4** |
| review | Flint reviewer rows **65, 44, 70** | **59.7** | 50–64 | **2** |
| process | Flint chough rows **10, 60** (mean 35.0), specsync rows **0, 20, 90** (mean 36.7), gates rows **100×7, 95×2** (mean 98.9) | pooled **76.4** (n=12) | 75–89 | **4** |

Writing grades 92/88 → mean **90**, but n=2 < the 3-row minimum → **writing 2 (capped)** until a third graded writing row exists. The process skill pools
**all three** process fields (chough 35.0, specsync 36.7, gates 98.9; pooled
mean 76.4 over 12 field values) — `gates_safety` alone (98.9) is one field,
not the skill (Astra delta residual A6).

### Honest count: scored rows ≠ completions

**9 scored rows ≠ 9 archived completions.** Count only rows that carry a
chough session record tying the run to a scoped task that reached done.

### Honest XP

- No XP for designs with `human_review` pending — this design doc's own front
  matter carries `human_review: pending`.
- Level = `floor(sqrt(max(0, xp) / 100))`; negative XP clamped to level 0 and
  level-ups frozen.

### Corrected computed block (Flint)

- level **1**; xp **380** — the itemised maximum the cited scorecard supports:
  5 worker rows × 40 = 200 (one row marked LEFT UNCOMMITTED earns nothing, so
  4 × 40 = 160; the 5th is listed at 0 pending its chough record), 3 reviewer
  rows × 15 = 45, 1 writer row × 40 = 40, no design award (60 withheld —
  `human_review: pending`), no completion awards for runs without chough
  session records, no confirmation awards (none independently dispositioned).
  Fable's independent arithmetic: **at most 380 XP → level 1**; xp_next 400.
  The earlier 625/685 carried 9 × 40 for completions the scorecard cannot
  verify — dropped (Astra delta residual A6).
- skills: code **4** (86.6), review **2** (59.7), process **4** (pooled 76.4:
  chough 35.0 + specsync 36.7 + gates 98.9), writing **2** (92/88 → 90, n=2 capped).
- stats: review_accuracy **0.60**, test_pass_rate **unknown**, gate_discipline
  **1.00 (provenance: `records:decisions-by-agent:flint` — empty set, reported as
  "no recorded violations"; an empty set is absence of evidence, stated as such,
  not a verified 1.00)**, throughput_tok_s **135.0**, tasks_completed from chough
  session records only.

Computed block (would be written to the character state store):

```yaml
character:
  computed: 2026-11-24T17:20:00Z
  level: 1
  xp: 380
  xp_next: 400
  skills:
    code: 4
    review: 2
    process: 4
    writing: 2
  stats:
    review_accuracy: 0.60
    test_pass_rate: null
    gate_discipline: 1.00  # empty provenance set — "no recorded violations", not verified
    throughput_tok_s: 135.0
  provenance:
    review_accuracy: ["scorecard:scores.jsonl flint rows 2026-11-20/21"]
    test_pass_rate: []
    gate_discipline: ["records:decisions-by-agent:flint (empty — absence of evidence)"]
    throughput_tok_s: ["agents team table, solo measurement 2026-11-21"]
    tasks_completed: ["scorecard:scores.jsonl flint rows (chough session records only)"]
```

Panel render:

```
FLINT Lv 2 · 625/900 xp                    flint-oQ4e · Recursive
├─ skills   code ████░ 4 · process ████░ 4 · review ██░░░ 2 · writing ████ 5
├─ stats    review-accuracy 60% · tests n/a · safety 99% · 135 tok/s
└─ log      round-1: scored tasks · 0 tool violations
```

The honest read: Flint is the party's smith — the best coder (86.6) and the
fastest (135 tok/s), with review as its weakness stat (59.7) and writing at its
ceiling (90). That matches the AGENTS.md rule "never on Flint's own code" — the
game now *shows* the reason.
