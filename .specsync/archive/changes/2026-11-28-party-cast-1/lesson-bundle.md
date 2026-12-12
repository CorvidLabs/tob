# Lesson bundle: party-cast-1

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Party-cast-1
- **Kind**: Feature
- **Specs**: core
- **Paths**: README.md, Sources/TobKit/Character.swift, Sources/TobKit/Council.swift, Sources/TobKit/EvidenceLedger.swift, Sources/TobKit/Harness.swift, Sources/TobKit/HarnessSessionStore.swift, Sources/TobKit/HerdrHarness.swift, Sources/TobKit/Party.swift, Sources/TobKit/SeatsConfig.swift, Sources/tob/Tob.swift, Tests/TobKitTests/AgentPartyCouncilTests.swift, Tests/TobKitTests/CharacterTests.swift, Tests/TobKitTests/EvidenceLedgerTests.swift, Tests/TobKitTests/HarnessRealPathTests.swift, Tests/TobKitTests/PartyCastTests.swift, Tests/TobKitTests/SeatsConfigTests.swift, Tests/TobKitTests/TobCommandTests.swift, specs/core/core.spec.md
- **Acceptance**: Characters read from the user's seats config (TOB_SEATS) with an honest empty roster when missing; a configured seat with no evidence renders an honest empty sheet at level 0; roles + party file + tob party cast bind declared roles to configured seats with hard-requirement refusals and cast-time binding digests; tob agent <name> do quest | status | send | stop work through the harness trait with sessions outliving the starting command (cross-process outcome persistence); tob agent party <party> "<message>" fans out to advisor seats in turn under one shared deadline, writes per-seat verdict files, prints every reply plus a disagreement line, and records the round in the quest log; the evidence ledger (~/.local/share/tob/ledger/events.jsonl) is hash-chained, refuses rows without citation, and the panel unions+dedups ledger awards with scorecard rows; XP stays display-only; swift test passes (293/0).

## Evidence

- Verification commit: `11ef4411d3f9ba1292c87dbbea426eece8d1ac46`
- Base commit: `91becbe5cf3255c025d531619aec718c13668812`
- Verified by: `specsync check --spec core`

## From the change's context.md

# Context — party-cast-1

## Why

Leif's work plan Tracks B+C, with four interview decisions (pi chat t14z,
2026-11-27): characters come from user config ONLY
(`~/.config/tob/seats.toml`, `TOB_SEATS` override; README documents the
format; nothing machine-specific ships); XP feeds first from scorecards +
merged-PR records; the party council fans out to advisor seats in turn and
collects verdict files; the advisor review round covers all tracks so far.

## Design anchors

- docs/DESIGN-party-layer.md: roles, party file, cast, section 9.2 commands,
  section 9.3 council.
- docs/DESIGN-character-layer.md: evidence sheets, honest empty state.
- The harness design lists cross-process outcome persistence as deferred —
  section 9.2's commands need it, so it is built FIRST here (the work plan
  says: build what a chosen feature needs; this is that dependency).
- XP stays display-only: it never influences dispatch, prompts or ranking.

## Out of scope (Leif's deferred list — do NOT build)

Review-independence enforcement (party-layer §7), the quest board/claiming
(§5.3, 5.4, 5.7), guild and project override layers (§3, 4). If a chosen
feature cannot work without one of these: stop at that point, say which
dependency was hit, offer the smallest stand-in. Rewards are specified next
to the board and casting next to the independence levels — the two expected
collisions.

## Dead ends

(none yet)

## From the change's design.md

# Design — party-cast-1

## Grounding

The design docs pin most of this; this change implements, it does not
redesign. Key readings: party-layer §6 (cast algorithm — filter, score, fit,
budget, assign, write), §9.1–9.3 (trait-only agent surface, command table,
council), character-layer §4 (award kinds), harness-layer §2 (trait:
spawn·send·read·wait·ls·kill; durable turn handles; detached supervisor).

## Leif's decisions reshape two spec points (recorded, not invented)

1. **Council WITHOUT the quest board.** Party-layer §9.3 opens with "reads
   the quest board first" — the board is §5.3–5.5, DEFERRED by the work
   plan. Leif chose "fanout to advisor seats (Recommended)": the message
   goes to advisor-role seats in turn, each writes a verdict file, tob
   collects and prints every reply plus a disagreement line. This is the
   smallest stand-in the work plan anticipated: a council with no board, no
   claim, no lead-dispatch step (the convening message names the task; the
   lead-agent — me — still makes judgement calls; tob drives mechanics).
   The §9.3 protocol's bounded-exchange and honest-outcome rules are kept;
   the board-dependent parts (claim on convening, dispatch plan) are not
   built.
2. **Cast WITHOUT the full §6 scoring machine.** Leif chose user config
   only, and the work plan defers guild/project overrides (§3–4). The cast
   binds ROLES to CONFIGURED SEATS from `~/.config/tob/seats.toml`
   (`TOB_SEATS` override), refuses loudly (TOB-6) when a role's hard
   requirements cannot be met by any configured seat, and writes the pinned
   party file with seat references + cast-time binding digests (re-validated
   on every spawn — the §6 step-7 rule is cheap and load-bearing, so it is
   in). Affinity scoring, memory fit and concurrency budget wait for the
   provider layer's measured profiles.

## Components

1. `SeatsConfig` (TobKit): parse `~/.config/tob/seats.toml` (TOB_SEATS
   override); Seat = name, harness, template, model?, provider?. Missing
   file = empty roster + plain pointer to the README format (never a
   built-in example).
2. Roster honesty: `agent status` characters = configured seats; no evidence
   = empty sheet at level 0, n/a stats (existing honest rendering kept; the
   hard-coded three-model list and the Flint sample default are removed).
3. Outcome persistence (harness): session + turn records under
   `~/.local/share/tob/sessions/` keyed by seat name, written by the spawner
   and read by later invocations; a turn tob never waited on reports
   `.unobserved`.
4. Party file: `~/.local/share/tob/parties/<name>.toml` — composition (role
   → character/seat reference) + seat half (binding digests, machine-only,
   never committed). `tob party cast --party <name>` binds roles to seats;
   hard-requirement refusals name what is missing; `--shape` presets kept
   minimal (the doc's three-seat example).
5. Agent commands (§9.2): `tob agent <name> do quest <id>` (spawn if needed
   → consume launch handle → send quest goal), `status` (state + last turn
   outcome + character history), `send <text>` (one turn, handle returned,
   retry-wait never resends), `stop` (kill, idempotent).
6. Council: `tob agent party <party> "<message>"` — advisor-role seats in
   turn, spawn → launch handle → one send → wait (shared deadline), verdict
   file per seat under the session dir, collected printout + disagreement
   line when verdicts differ; quest log entry records the round.
7. XP kinds (Track F first slice, per Leif): merged-PR records and review
   verdicts feed delivery + review-accuracy awards; gate outcomes feed
   gate-discipline; tok/s samples feed throughput. All display-only; no
   evidence = n/a.

## XP never enters dispatch (unchanged rule)

No score, ranking, prompt or claim decision reads XP or level. The panel and
records display it; that is all.

## From the change's testing.md

# Testing

- Unit tests: seats reader (missing/empty/malformed config), roster honesty
  (no-evidence sheet at level 0), cast refusal paths, outcome persistence
  across processes (spawn a child that writes, parent reads), council
  verdict collection (two agreeing, two disagreeing), XP award mapping.
- The real commands are tested the way they ship: handler-level, with the
  test env pinned (unset TOB_* in the body, restore in defer).
- swift test full suite green; chough cases check exit 0.

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-core-27 | SeatsConfigTests (roster parse, missing/empty config honest-empty pointer); CharacterTests with TOB_LEDGER isolation (no-evidence sheet at level 0, exact award math); live verification on this machine: real 5-seat config renders exactly those characters, FLINT Lv1 245/400 with ledger+citation provenance, FABLE honest empty sheet; PartyCastTests + AgentPartyCouncilTests (cast refusals, binding digests, council verdict files, disagreement line, shared deadline); HarnessRealPathTests + TobCommandTests (agent send/stop/do through the trait, refusal paths); EvidenceLedgerTests (chain tamper refusal, dedup, no-citation-no-row, CLI round trip); full suite 293/0 on this tree (fledge run test exit 0). |

## Where these lessons go

- `specs/core/context.md`
