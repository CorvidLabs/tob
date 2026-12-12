---
title: "Character layer design — agents as characters with evidence-fed stats"
date: 2026-11-24
author_model: orchestrator (pi-t14z / GLM + Qwen team direction by Leif)
kind: design
tags: [character-layer, rpg, profiles, quest-q-10, tob-issue-33]
sources: [quest q-10, tob issue 33, docs/ARCHITECTURE.md, docs/AGENTS.md, agents/INDEX.md, docs/evidence/flint-scores.jsonl (redacted extract of ~/local-ai-bakeoff/onboarding-2026-11-21/scores.jsonl), docs/QUEST.md]
agent_review: pass  # council delta round 9 (Astra + Fable)
human_review: approved  # Leif, pi chat, 2026-11-24: 'I approve'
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
seated models (glm, qwen, bonsai) + any agent a user names.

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
    gate_discipline: null   # empty provenance set: schema rule = null until evidence exists
    throughput_tok_s: null  # no ledger evidence in this window yet
    tasks_completed: 17
  provenance:
    review_accuracy: ["scorecard:scores.jsonl"]
    test_pass_rate: []      # unknown: no evidence source in window
    gate_discipline: []     # null stat = empty provenance list (schema rule)
    throughput_tok_s: []    # null stat = empty provenance list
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
| A block independently dispositioned (§4 counterparty rule) | 25 | ledger ← disposition record |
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

**Levels are monotonic; displayed stats are windowed.** Monotonicity has
**one mechanism** (Astra delta round 2: the two competing rules are merged):
after any XP change:
`level = (violation open) ? running_max_from_ledger_replay
                          : max(running_max_from_ledger_replay, floor(sqrt(max(0, xp) / 100)))`
— `previous_level` is not stored state (stored blocks are recomputed, §3); the running max is
what a fresh replay of the ledger produces. While a violation is open the branch **holds** the
running max — a frozen level-2 character at 900 XP stays level 2 until the violating record is
cleared; clearing it lets the formula resume — the **branch is the whole
rule** (there is no separate XP-floor rule). Worked case (delta round 1
residual A5): a level-2 character at 400 XP takes the −100 row — which
**opens** a violation — → XP 300 → `floor(sqrt(300/100))` = 1 → the branch
holds it at **level 2**, showing 300/900 toward level 3, and level-ups are
frozen; when Leif clears the record at 300 XP the branch closes and the
formula resumes. With a violation open, the same character at 900 XP holds
level 2 despite qualifying for level 3 (the branch, not the max). Only the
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
SAMPLE Lv 2 · 650/900 xp                   (sample agent)
├─ skills   code ███░░ 3 · review ██░░░ 2 · process ████░ 4
├─ stats    review-accuracy 55% · tests n/a · gate-discipline n/a
├─ party    CorvidLabs (with GLM 🔮 Lv 5, QWEN 🌙 Lv 4)
└─ log      today: 2 quests · 1 design · 1 block (confirmed) · 3 reviews
```

(The panel is a **sample render** — invented agent, invented numbers — showing
the layout only; FLINT's real computed block is the appendix, and no real
number appears here.)

- One line per character; `--panel <name>` renders the full sheet
  (`--json` for agents; TOB-8 one command per job). The example panels use
  box-drawing and emoji glyphs; a strict-ASCII fallback is a Leif decision
  for the implementation slice.
- **Parties** are quests with 2+ assigned workers (from `tob quest` state).
- **Guilds** are repos/orgs (CorvidLabs = a guild; a second studio = allied).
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
  every repo and every agent's own store). Agents run as the same user, so
  filesystem permissions alone do not protect the ledger — the intended control is
  that no agent has a code path to it: only tob writes, and the hash chain
  makes any hand-edit detectable — though as the integrity rule below says,
  until the two mitigations ship this is a convention, not a control (see integrity rule).
- **Record shape:**
  `{seq, ts, actor, kind, claim, evidence, witness, prev_hash}` — `seq` is
  the ledger-assigned monotonic number; `actor` is the seat (agent runtime +
  model) the event is attributed to; `kind` is one of the award/evidence
  kinds (§4); `claim` is what happened; `evidence` links the underlying
  record (a chough session id, a CI run URL, a gate id); `witness` is tob
  itself (the writing process, with its own signature line in the file
  header); `prev_hash` chains each record to the previous one.
- **Integrity rule:** only tob writes the ledger (agents have no code path to
  it); each record hashes the previous one, so any edit or deletion after the
  fact breaks the chain and the panel renders ⚠ unverified; `tob ledger
  verify` walks the chain and reports the first break. **The cheapest attack,
  named honestly:** an agent running as the same user can append a correctly
  chained forged record — neither the chain nor the no-code-path convention
  stops that. Two mitigations, both required for the ledger to be a control
  and not just a convention: (1) every award's `evidence` link is
  cross-checked at award time against the artifact it claims (the CI run
  exists, the gate record exists, the chough session reached done) — a forged
  record whose evidence does not resolve is refused; (2) the ledger head hash
  is anchored where agents cannot rewrite history (the scheduled CI job below).
  Until both ship, the ledger is a convention, and the docs say so. **Honest limit:** an
  unkeyed hash chain detects edits and deletions of individual records, but
  not a wholesale rewrite or tail truncation that re-chains cleanly. Closing
  that gap is an implementation-slice item: anchor the ledger head hash where
  an agent cannot rewrite history (a CI job records the head hash on a
  schedule; divergence = tamper). The ledger is the **only** source for award
  provenance — the award table's `records:…` citations mean "a ledger record
  whose `evidence` links that record", never a store an agent can write
  (Astra delta residual A6).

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
The bake-off scorecard (the source of the committed extract) is the adapter
contract. Review lane: qwen38-reviewer → glm53-reviewer → Leif's gate.

## 11. Depth-slice schema (q-10, 2026-11-26)

The depth slice implements §4 (XP/levels) and §6 (provenance) over the
scorecard stores. The approved formulas and rules above are unchanged;
this section is the implementation contract for `Sources/TobKit/Character.swift`
(change `character-layer-depth-slice-…`, scope gate 2026-11-26).

### 11.1 Profile front-matter schema (extended)

The tracked `agents/<model>/profile.md` front matter gains two blocks;
the existing keys (`title`, `date`, `author_model`, `family`, `role`,
`kind`, `tags`, `sources`, `agent_review`, `human_review`) are unchanged.

`character_config:` — the computed-economy configuration (defaults in
parentheses), human-editable:

```yaml
character_config:
  level_curve:
    curve: sqrt          # the only value 1.0 accepts (§9 open question)
    base: 100            # xp per level step (100)
  xp_awards:
    completion: 40       # scoped task completed (§4 table)
    review_verdict: 15   # a review verdict delivered (pass or block)
    completion_min_chough: 50   # adapter threshold, §11.3
```

`character:` — the computed block, exactly the §3 shape (`computed`,
`level`, `xp`, `xp_next`, `skills`, `stats`, `provenance`). Computed
blocks are not written into the tracked `profile.md` by this slice
(deferred per §3): `tob agent status` computes them fresh from evidence
and renders them; the block schema is what `tob agent update` will later
write into the user-owned state store (§6, A8).

### 11.2 Level curve (config in the profile schema)

`level = floor(sqrt(max(0, xp) / base))`, 0-indexed; `xp_next = base * (level + 1)^2`.
`curve` is the only knob 1.0 accepts — `sqrt`, the approved §4 formula; the
other §9 options (linear, season resets) stay Leif's open question and are a
plain validation error until chosen. `base` is a positive integer, default 100.
Boundaries (base 100): xp 0 → 0 (next 100), 99 → 0, 100 → 1, 399 → 1, 400 → 2,
899 → 2, 900 → 3, 10000 → 10. The `max(0, …)` clamp is the domain guard that
keeps a −100 row from producing NaN (§4).

### 11.3 Scorecard adapter contract

The committed extract `docs/evidence/flint-scores.jsonl` is the adapter
contract: one JSON object per line with `ts`, `role` (`worker` | `reviewer` |
`writer`), `task`, `repo`, `scores` (nullable 0–100 fields: `tool_calls`,
`chough`, `specsync`, `hi`, `code`, `swift`, `gates_safety`,
`review_accuracy`, `writing_accuracy`, and `test_pass_rate` when a store
has it), `minutes`, `tool_calls`, `tool_errors`, `notes`.

Skill field mapping (mean computed **unrounded** over the window, then banded):

| skill | fields |
|---|---|
| code | `code` |
| review | `review_accuracy` |
| writing | `writing_accuracy` |
| testing | `test_pass_rate` |
| process | pooled non-null values of `chough`, `specsync`, `gates_safety` (one pool, §4 appendix) |

Skill level: the band of the unrounded mean — 0 = no values, 1 = <50,
2 = 50–65, 3 = 65–75, 4 = 75–90, 5 = ≥90, so a mean of exactly 65 is band 3,
exactly 75 is band 4, exactly 90 is band 5 (§4's integer phrasing read over
real means; the band is computed from the unrounded mean, never a rounded one).
With fewer than 3 scored values the skill is capped at level 2 (a single 95
must not make a 5, §4).

XP awards computable from scorecard rows (the full §4 table stays
ledger-fed; these are the two kinds rows can evidence, display-only per §4):

- **Review verdict (15):** a row whose `role` is `reviewer` — a delivered
  verdict; pass or block both count (v0 semantics).
- **Scoped task completion (40):** a `worker` row whose `scores.chough` is
  present and `>= completion_min_chough` (default 50), deduplicated per
  `task`. This is the v0 adapter's
  deterministic read of the ledger rule "only rows tied to a chough session
  record that reached done count" (§4 appendix): a chough grade at or above
  the passing line is a scoped task completed under chough, and the
  LEFT-UNCOMMITTED row (chough 10) scores below it and earns nothing. When
  the ledger ships (§6) it becomes the completion source and replaces this
  proxy; scorecard rows and ledger rows never double-count because the §4
  one-award-per-key rule applies to the union.

Stats (windowed; every one carries a provenance list, §11.4):
`review_accuracy` = mean of `review_accuracy` / 100 (two decimals; null
without rows), `test_pass_rate` = mean of `test_pass_rate` / 100 (null without
rows), `gate_discipline` = null in this slice (no decision records exist to
cite; §6 rule: missing evidence is null, never a fabricated 1.00),
`throughput_tok_s` = null (no ledger evidence yet, §1), `tasks_completed` =
count of completion-qualifying rows (from chough session records once the
ledger feeds them).

### 11.4 Provenance citation grammar

Every stat line — `review_accuracy`, `test_pass_rate`, `gate_discipline`,
`throughput_tok_s`, and `tasks_completed` — carries a provenance list of
citations; an empty list means unknown (the §3 schema rule: a null stat
renders with an empty list). Skill means do not carry per-skill provenance
(§3 puts provenance on the stat lines; a skill's input rows are recoverable
from the scorecard plus the §11.3 mapping).

- `scorecard:<file>:<row>:<ts>` — one scorecard row (1-based line number,
  the row's own `ts` string; `<file>` is the path the store was loaded from).
- `chough:<session-id>` — a chough session record.
- `review:<session-id>` — a review verdict session.
- `decision:<gate-id>` — a recorded human decision.

The scorecard kinds compute now (rows 1, 2, 7 cite `review_accuracy`; the
completion row cites `tasks_completed`); the ledger kinds are grammar only
until the ledger feeds them. The `--explain <stat>` surface (deferred with
the writer) prints exactly these citations.

### 11.5 Panel render (golden output)

v0 (q-18, merged) ships the sheet layout this section pins; the depth slice
adds the per-stat provenance lines, the `tests` stat, and `--profile`, and
changes nothing else about the layout. `tob agent status` prints one line per
seated character, then one provenance line whose clauses stay separate
(q-5 finding 4): `scorecard: <seat> <scorecard path> (<n> rows)` naming a
seated character that really has a scorecard — or `scorecard: none (no seated
character has <tob workspace>/docs/evidence/<seat>-scores.jsonl)` when none
does — then, when the ledger carried rows, `ledger: <ledger path> (<m> rows) ·
witnessed <w> · unwitnessed <u>` plus a count of the ledger rows whose actor is
not on the roster (`<k> of <m> rows name an actor off the roster (<actor> <n>, …)`),
because XP is awarded only where a row's actor equals a roster id and those
rows otherwise pay nobody in silence; `--panel <name>` renders the full sheet;
`--ascii` swaps the box-drawing and
block glyphs for strict ASCII (the §5 fallback flag; default keeps the
box-drawing form); `--json` prints one sorted-key JSON object per command
(TOB-8). Scorecards come from `--scorecard <path>` (repeatable; default one
file per seated character, `<tob workspace>/docs/evidence/<seat>-scores.jsonl`
— q-5 finding 4 replaced the single hard-coded `qwen4-scores.jsonl`, which left
every other seat's evidence unread and made the provenance line print the first
roster character's empty source); stored blocks, when
present, live flat at `$TOB_CHARACTERS/<id>.json` (default
`~/.local/share/tob/characters/`, §6 A8) and drive the stale `⚠` marker only.
Seated characters are the local team from the seats config (`glm`, `qwen`,
`bonsai`); `--profile <path>` (depth) reads the `character_config:` block from
that profile's front matter (per §11.1) and drives the computation — it does
not change who is seated.

The sheet, on the committed extract (`--scorecard
docs/evidence/flint-scores.jsonl --panel flint`): skills in fixed order
(`code, review, process, writing, testing`; zero skills rendered, capped
skills annotated), stats with their row-level provenance lines (one line per
stat with a non-empty citation list, in stat order, then `tasks_completed`),
party, log (the newest row's task):

```
FLINT Lv 0 · 85/100 xp
├─ skills   code ████░ 4 · review ██░░░ 2 · process ████░ 4 · writing ██░░░ 2 (capped, n=2) · testing ░░░░░ 0
├─ stats    review-accuracy 60% · tests n/a · gate-discipline n/a · throughput n/a
│          review_accuracy: scorecard:docs/evidence/flint-scores.jsonl:1:2026-11-20 20:30, scorecard:docs/evidence/flint-scores.jsonl:2:2026-11-20 21:10, scorecard:docs/evidence/flint-scores.jsonl:7:2026-11-21 01:25
│          tasks_completed: scorecard:docs/evidence/flint-scores.jsonl:8:2026-11-21 10:05
├─ party    party: none
└─ log      #55 review fixes (7 findings across 6 files)
```

Roster line: name (uppercased) + ` Lv <level> · <xp>/<xp_next> xp`. Stats
line: `review-accuracy <pct>%` (the stat value × 100, whole percent —
`60%`), `tests <pct>%` when `test_pass_rate` has evidence else `tests n/a`,
`gate-discipline n/a`, `throughput n/a` (both null in this slice, §11.3).
`--ascii` maps `├`/`└`→`+`, `─`→`-`, `│`→`|`, `█`→`#`, `░`→`.`,
`⚔`→`F`, `🌑`→`Q`, `🔮`→`G`, `⚠`→`?`, and **every other non-ASCII byte
(including the `·` separator) → `-`**; the output is byte-<0x80.
The golden test pins the exact sheet (default and `--ascii`) from an actual
run, never hand-typed arithmetic.

## Appendix: worked example — FLINT's character block from real data

Sources: [`docs/evidence/flint-scores.jsonl`](./evidence/flint-scores.jsonl) (the 9 Flint rows,
2026-11-20/21, redacted extract committed) + chough session records from the
2026-11-24 fix round (fix-435…fix-440 implemented by flint-worker; reviews by
others).

### Honest recompute of the skill means

| Skill | Evidence | Mean | Band | Level |
|---|---|---|---|---|
| writing | Flint writing grades **92, 88** | **90** (n=2) | ≥90 but n<3 | **2 (capped, pending 3rd row)** |
| code | Flint code rows **80, 85, 88, 85, 95** | **86.6** | 75–89 | **4** |
| review | Flint reviewer rows **65, 44, 70** | **59.7** | 50–64 | **2** |
| process | Flint chough rows **10, 60** (mean 35.0), specsync rows **0, 20, 90** (mean 36.7), gates rows **100×7, 95×2** (mean 98.9) | pooled **76.4** (n=14) | 75–89 | **4** |

Writing grades 92/88 → mean **90**, but n=2 < the 3-row minimum → **writing 2 (capped)** until a third graded writing row exists. The process skill pools
**all three** process fields (chough 35.0, specsync 36.7, gates 98.9; pooled
mean 76.4 over 14 field values (2 + 3 + 9)) — `gates_safety` alone (98.9) is one field,
not the skill (Astra delta residual A6).

### Honest count: scored rows ≠ completions

**9 scored rows ≠ 9 archived completions.** Count only rows that carry a
chough session record tying the run to a scoped task that reached done.

### Honest XP

- No XP for designs with `human_review` pending — this design doc carried
  `human_review: pending` through the whole council loop (its design award of
  60 was therefore withheld in the worked example below); it flipped to
  `approved` only at Leif's design gate, after the example was computed.
- Level = `floor(sqrt(max(0, xp) / 100))`; the `max(0, …)` clamp is the
  formula's domain guard (no NaN), and the monotonic max above is what holds
  a level — level-ups frozen by the violating record, not by the clamp.

### Corrected computed block (Flint)

- level **0**; xp **85**, itemised (Fable's recount, corrected twice: the
  orchestrator's 380 and its own 245 both ignored the chough-record rule, and
  the 245 also paid the writer row, which has `chough: null` in scores.jsonl —
  under the ledger rule it earns nothing). Under the ledger rule only
  scorecard rows tied to a chough session record qualify as completions, and
  only two Flint rows carry a chough score at all (10 = the LEFT UNCOMMITTED
  row, which earns nothing, and 60). So: 1 worker completion × 40 = 40 (the
  chough-tied row) + 3 reviewer verdicts × 15 = 45 — **total 85, level 0**,
  xp_next 100. No design award (60 withheld — the front matter read
  `human_review: pending` when the example was computed); no
  writer award (`chough: null`); no confirmation awards (none independently
  dispositioned); the other 4 worker rows earn 0 pending chough records. The
  earlier 625/685/380/125 all carried awards the cited evidence cannot
  verify.
- skills: code **4** (86.6), review **2** (59.7), process **4** (pooled 76.4:
  chough 35.0 + specsync 36.7 + gates 98.9), writing **2** (92/88 → 90, n=2 capped).
- stats: review_accuracy **0.60**, test_pass_rate **unknown**, gate_discipline
  **null** (provenance: `records:decisions-by-agent:flint` — empty set; the
  schema rule is that missing evidence is null, so the stat renders null/"no
  recorded violations", never a fabricated 1.00), throughput_tok_s **null**
  (no ledger evidence yet — a number with no evidence is forbidden, §1),
  tasks_completed from chough session records only.

Computed block (would be written to the character state store):

```yaml
character:
  computed: 2026-11-24T17:20:00Z
  level: 0
  xp: 85
  xp_next: 100
  skills:
    code: 4
    review: 2
    process: 4
    writing: 2
  stats:
    review_accuracy: 0.60
    test_pass_rate: null
    gate_discipline: null  # empty provenance set — schema rule: missing evidence is null
    throughput_tok_s: null # no ledger evidence yet — a number with no evidence is forbidden (§1)
  provenance:
    review_accuracy: ["scorecard:scores.jsonl flint rows 2026-11-20/21"]
    test_pass_rate: []
    gate_discipline: []  # empty set: stat renders null (absence of evidence), not 1.00
    throughput_tok_s: []    # empty provenance list — no ledger evidence yet (solo measurements are context, not evidence)
    tasks_completed: ["scorecard:scores.jsonl flint rows (chough session records only)"]
```

Panel render:

```
FLINT Lv 0 · 85/100 xp                     flint-oQ4e · Recursive
├─ skills   code ████░ 4 · process ████░ 4 · review ██░░░ 2 · writing ██░░░ 2 (capped, n=2)
├─ stats    review-accuracy 60% · tests n/a · gate-discipline n/a (no recorded violations)
└─ log      round-1: scored tasks · 0 tool violations
```

The honest read: Flint is the party's smith — the best coder (86.6),
with review as its weakness stat (59.7; review-accuracy 60% — the same three rows, rounded differently) and writing at its
mean (90, n=2, capped at level 2 pending a third row). That matches the AGENTS.md rule "never on Flint's own code" — the
game now *shows* the reason.
