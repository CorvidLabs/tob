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
