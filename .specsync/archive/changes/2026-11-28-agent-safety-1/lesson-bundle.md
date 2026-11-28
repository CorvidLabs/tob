# Lesson bundle: agent-safety-1

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Agent-safety-1
- **Kind**: Feature
- **Specs**: core, quest
- **Paths**: README.md, CHANGELOG.md, Sources/TobKit/AgentCommandHarness.swift, Sources/TobKit/Character.swift, Sources/TobKit/Council.swift, Sources/TobKit/EvidenceLedger.swift, Sources/TobKit/Harness.swift, Sources/TobKit/HarnessSessionStore.swift, Sources/TobKit/HerdrHarness.swift, Sources/TobKit/Party.swift, Sources/TobKit/Quest.swift, Sources/TobKit/Seat.swift, Sources/TobKit/SeatsConfig.swift, Sources/TobKit/TobKit.swift, Sources/tob/Tob.swift, Tests/TobKitTests/AgentCommandHarnessTests.swift, Tests/TobKitTests/AgentPartyCouncilTests.swift, Tests/TobKitTests/CharacterTests.swift, Tests/TobKitTests/EvidenceLedgerTests.swift, Tests/TobKitTests/HarnessFakeHcTests.swift, Tests/TobKitTests/HarnessRealPathTests.swift, Tests/TobKitTests/PartyCastTests.swift, Tests/TobKitTests/QuestTests.swift, Tests/TobKitTests/SeatsConfigTests.swift, Tests/TobKitTests/TobCommandTests.swift, specs/core/core.spec.md
- **Acceptance**: Every command Leif froze (agent send/stop/do/party, ledger) is safe before it unfreezes: agent stop stops only the named seat's live session (a second live session survives, fake-hc tested); unknown agent names refuse with a plain message naming the seats file (no flint fallback); binding digests are compared before every spawn with cast-time and current bindings both named and template included; the harness wait contacts hc and honours its timeout so the advisor poll's shared deadline bounds the round for real (fake-hc tests for launch-handle and deadline paths; one supervised live poll + one live send recorded as pre-fix evidence, both confirmed the review); the poll sends the question once per advisor, takes verdicts from the reply turn (not the transcript's first line), isolates one advisor's error from collected answers, reports errors as errors and timeouts as timeouts, and exits non-zero on failure; seats come from one file ~/.config/tob/tob.toml (seats.toml removed, one parser, one seat type, optional role field, README example moved); roster has zero built-in names; home resolution honours $HOME; ledger: explicit work-item field keys the dedup, stored head hash + tob ledger verify catches last-row edits/truncation/forged appends/file replacement, lines hashed as written, torn final line reported with a repair path that never silently rewrites, award sizes fixed in the binary, ledger add removed (tob-only writer), panel+README say unverified until evidence is checked against artifacts; XP sources in difficulty order with quest-done gated on witnessed settled turns pending Leif's rule confirmation; .unobserved exits non-zero; timeouts are options with defaults; README built-versus-designed table matches reality; spawn uses tob-owned per-seat terminal names so shared-template seats are distinct. Tests: casting never reads character state. No award values changed; independence enforcement stays deferred.

## Evidence

- Verification commit: `ddd3bf9402a404b760124e6fd323d10759c92aa0`
- Base commit: `1cb4c45a1a07503a17480813bcdbd25f7d141c69`
- Verified by: `specsync check --spec core --spec quest`

## From the change's context.md

# Context — agent-safety-1

External review (Fable, fable-party.md, not-ready) of #57/main@1cb4c45. Leif's brief
2026-11-28: fix forward, nothing reverts. Commands agent send/stop/do/party + ledger
are FROZEN on the real machine until blockers close (fake-hc tests; supervised runs
only where the brief asks).

## LIVE evidence gathered 2026-11-28 (pre-fix, supervised)

1. `tob agent party main-five "…" → "council main-five: 0 verdict(s) from 2 advisor(s)"` +
   "timed out …: astra, fable" — **EXIT 0**. Review RIGHT: wait never contacts hc, the
   shared deadline bounds nothing, launch handles return at once, every advisor shows
   timed out. Failure also exits 0.
2. `tob agent send flint "…"` → `Error: harness: hc exited 5: t1cb is still starting`
   — **EXIT 0**. Review RIGHT: launch-handle consumption is a no-op, the send collided
   with the starting session. (Session t1cb did settle and ACK.)
3. `HOME=/tmp/empty-home tob agent status` → still renders the real roster and the real
   ledger path `/Users/tob/.local/share/tob/ledger (9 rows)` — home resolution ignores
   $HOME. Review RIGHT and worse than claimed (ledger path affected too).

## Standing constraints
- XP display-only (review confirmed intact); add a test that fails if casting reads
  character state.
- One award per (beneficiary, kind, work item).
- STOP-AND-ASK before: building the subquest-done rule (Leif has NOT confirmed the
  witnessed-turn rule), changing award values, independence enforcement, re-recording
  the approval, giving tob GitHub access for CI evidence, unsupervised real runs.
- party-cast-1's approval citation is annotated (conditional merge instruction applied
  17s after a send-back), not erased; the definition goes to Leif with his own words
  after the fixes.

## From the change's design.md

# Design

- `HerdrHarness.wait(session:timeout:)` shells to `hc read <session>` (or the hc
  wait/read surface) honouring the timeout; `send` no longer blocks without one.
  Callers updated in the same commit.
- Advisor poll: per-advisor sequence spawn-if-needed -> consume launch handle ->
  one send -> wait on the reply turn against the shared round deadline (recomputed
  per member); verdict text = the reply turn's output; outcome map keeps collected
  verdicts on a later member's error; round exit non-zero unless every advisor
  returned a verdict.
- One seats file: `SeatsConfig` becomes the single parser over `~/.config/tob/tob.toml`
  (`[seats.<name>]` tables, optional `role`, `harness`, `template`, `model`);
  Tob.swift's second parser and duplicate seat struct are deleted.
- Ledger v2 rows: `{seq, ts, actor, kind, work_item, claim, evidence, witness,
  prev_hash}`; head hash stored alongside; `verify` re-walks and compares.
- Binding digest: sha256 over (seat name, template, harness, model) — compared at
  spawn; mismatch refuses naming cast-time and current values.

## From the change's testing.md

# Testing

Strategy: every fix lands with the test that proves it closed. All agent/harness
tests run against a fake `hc` executable driving the REAL HerdrHarness path (no mock
harness). Per the hands-off rule, real-machine commands are frozen; the only live
runs are the supervised ones this brief asks for (done pre-fix: poll, send, empty-HOME;
re-run post-fix to prove honest outcomes and non-zero failure exits).

## LIVE post-fix re-runs (supervised, 2026-11-28)

1. `tob agent stop flint` → `stopped flint: ["t1cb"]`, live sessions 82 → 81, the
   disposable other session untouched (LIVE 1, B1 proven on the real machine).
2. `tob agent send flint "Reply with the single word ACK."` → exit 0, `t1cp done`,
   transcript contains the text exactly once (LIVE 2, send-once + settle proven).
3. `tob agent party main-five "…"` → exit 0, `1 verdict(s) from 2 advisor(s)`,
   astra's verdict from its reply turn, fable honestly timed out (LIVE 3).
   Also caught live and fixed en route: hc ls reports terminal status as a plain
   string for some terminals (decoder now accepts both), the first send to a
   just-launched session exited 5 "still starting" (send now retries with backoff,
   text still sent once), legacy ledger rows without work_item broke the chain
   walk (chain now hashes lines as written), and the cast ignored the declared-role
   aliases (normalization wired into the role match).

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-core-27 (amended) | SeatsConfigTests: tob.toml parse, role field, seats.toml leftover refused with migration hint; empty-HOME run prints pointer, exit 0; roster renders exactly the configured seats; cast refuses duplicate/unknown roles. |
| REQ-core-36 | Fake-hc: second live session survives `agent <name> stop`; unknown name refuses naming the seats file; unimplemented harness refuses; no-template refuses; spawn-if-needed; text sent once; .unobserved exits non-zero; unknown quest prints why. |
| REQ-core-37 | Fake-hc driving HerdrHarness: launch-handle path honours timeout; shared round deadline bounds the round; poll verdicts from reply turns; one advisor's error preserves collected answers; blocked/no-turn is not a verdict; non-zero exit on failed round. |
| REQ-core-38 | Ledger: work-item dedup; verify catches last-row edit, truncation, forged append, replaced file; hash-as-written; torn final line reported + repaired without silent rewrite; award sizes in binary (no --profile read); ledger add removed; binding digest compared before spawn (template included) with both bindings named; casting-never-reads-character-state test. |

## Where these lessons go

- `specs/core/context.md`
- `specs/quest/context.md`
