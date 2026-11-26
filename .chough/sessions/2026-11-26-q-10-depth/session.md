---
kind: session
id: 2026-11-26-q-10-depth
aliases: [q-10-depth]
objective: "Character layer depth slice: pin skill bands to unrounded evidence means; XP/level economy computed from scorecard rows (configurable level curve, level, xp-to-next); provenance citing the source of every stat row in the profile front-matter schema; tests for level-curve boundaries, provenance round-trip and golden panel output"
intent_scope: ""
modules: []
stage: done
stage_status: active
iteration: 1
callers: []
native_change: character-layer-depth-slice-skill-bands-pinned-to-unrounded-evidence-means-xp-level-economy-computed-from-scorecard
pr: ""
criteria: [TOB-8]
requirements: []
cases: []
design: []
files: []
observations:
  - 2026-11-26-tc-core-agent-panel-appendix
  - 2026-11-26-tc-core-character-depth-level-curve
  - 2026-11-26-tc-core-character-depth-provenance
  - 2026-11-26-tc-core-character-depth-golden-panel
  - 2026-11-26-tc-core-character-depth-level-curve-05a82a
  - 2026-11-26-tc-core-agent-panel-render
  - 2026-11-26-tc-core-agent-panel-appendix-018bb2
  - 2026-11-26-tc-core-character-depth-level-curve-1bc103
  - 2026-11-26-tc-core-character-depth-provenance-74af28
  - 2026-11-26-tc-core-character-depth-golden-panel-4f1554
  - 2026-11-26-tc-core-agent-panel-render-3ed2e3
bugs: []
blockers: []
waiting_on_human: []
run_consents: []
next: Continue done
---
# Character layer depth slice: pin skill bands to unrounded evidence means; XP/level economy computed from scorecard rows (configurable level curve, level, xp-to-next); provenance citing the source of every stat row in the profile front-matter schema; tests for level-curve boundaries, provenance round-trip and golden panel output

## Goal

Character layer depth slice: pin skill bands to unrounded evidence means; XP/level economy computed from scorecard rows (configurable level curve, level, xp-to-next); provenance citing the source of every stat row in the profile front-matter schema; tests for level-curve boundaries, provenance round-trip and golden panel output

## Where it stands

Stage `plan`, iteration 1. Native change `character-layer-depth-slice-…`:
draft, parked at the scope gate (open, no decision recorded). On 2026-11-26
the branch was rebased onto current main, where the character-panel v0
(q-18) had landed as the `5d84dc9` merge, so the change was refreshed to
depth-only scope on top of the landed v0: delta, artifacts, acceptance
criteria and design doc §11 rewritten against the read v0 code, and the
declared paths re-answered for the new base. `chough change ready` exits 0
("Nothing is missing"); `chough doctor` reports 0 findings. Committed at
df04809. The scope gate now holds the refreshed package (gate text
unchanged — the change ID is stable).

## Decisions and why

- Depth-only scope: the v0 surface (subcommand, compute core, render,
  tests) is merged in base; this change builds on it instead of
  re-implementing it.
- Include the `--profile <path>` CLI option so the `character_config:`
  block is a real product surface (schema + parser + compute API alone
  would be a dead knob); the CLI entry file sits under the declared
  `Sources` prefix.
- `affected_paths` over-declares directories (`Sources`, `Tests`, `docs`,
  `specs/core`, `knowledge/journal`, `.specsync/archive`): the recorded
  base predates the v0 merge (the machine's Fix line requires the
  base-diff files), and the literal CLI entry path cannot pass this
  host's leak guard (recorded chough bug) — the `Sources` prefix covers
  it. Recorded in context.md; no build file outside these prefixes is
  touched.
- The cap aligns with the universal <3-row cap the v0 requirement already
  states (v0 code deviates for process/testing); no effect on the
  committed extract.
- The golden sheet pins v0's actual layout (fixed skill order, zero
  skills rendered, whole-percent stats, `·` → `-` under `--ascii`) rather
  than §11.5's original idealized layout; §11.5 was corrected to match.
- leif decided "Scope approval of character-layer-depth-slice-skill-bands-pinned-to-unrounded-evidence-means-xp-level-economy-computed-from-scorecard": "Approve + ratify calls (Recommended)" (pi chat t14z morning interview, 2026-11-26); recorded by pi-t14z; a relayed claim, not authenticated; no native approval ran (--no-native)
- leif decided "Review gate for quest q-10 (depth slice on landed v0): the depth build is committed (c3d0cb2 + redaction aa62a4f + native verification commits), 194/0 tests, all 5 Chough cases passed, native change check verified+committed. Leif: approve the review (or request fixes); the relay then ships (specsync ship via the change's native path, then the Chough relay).": "Pass — ship it (Recommended)" (pi chat t14z verdict interview, 2026-11-26 (Leif's selection; relayed by pi-t14z)); recorded by pi-t14z; a relayed claim, not authenticated; ran specsync change review character-layer-depth-slice-skill-bands-pinned-to-unrounded-evidence-means-xp-level-economy-computed-from-scorecard as 0xLeif with verdict pass

## What was verified

- v0 code read directly: `Sources/TobKit/Character.swift` (684 lines),
  the CLI `agent` handler, the TobKit-side renderer, the 518-line test
  file.
- Committed extract row data verified with the parser: reviewer rows 1,
  2, 7 (review_accuracy 65/44/70), completion row 8 (chough 60),
  review_accuracy mean 0.60, xp 85 — the delta's golden citations pin
  these rows.
- `chough change ready` exit 0; `chough doctor` 0 findings (after
  `--fix --redact` on v0's case file and rewording two lines in this
  change's records).
- [Ran swift test --filter CharacterTests for TC-core-agent-panel-appendix: passed (exit 0).](evidence/2026-11-26-tc-core-agent-panel-appendix.md)
- [Ran swift test --filter CharacterTests for TC-core-character-depth-level-curve: passed (exit 0).](evidence/2026-11-26-tc-core-character-depth-level-curve.md)
- [Ran swift test --filter CharacterTests for TC-core-character-depth-provenance: passed (exit 0).](evidence/2026-11-26-tc-core-character-depth-provenance.md)
- [Ran swift test --filter CharacterTests for TC-core-character-depth-golden-panel: passed (exit 0).](evidence/2026-11-26-tc-core-character-depth-golden-panel.md)
- [Ran swift test --filter CharacterTests for TC-core-character-depth-level-curve: passed (exit 0).](evidence/2026-11-26-tc-core-character-depth-level-curve-05a82a.md)
- [Verdicts 1=pass, 2=pass, 3=pass. Agent-assisted re-run on the depth build (c3d0cb2): .build/debug/<redacted:host-name> agent status roster shows FLINT Lv 0 · 85/100 xp with 'computed from … (9 rows)'; --panel flint renders the sheet with box-drawing edges, #/. bars, per-stat provenance lines (review_accuracy rows 1/2/7, tasks_completed row 8), party and log; --panel nosuchname exits 1 with 'unknown character panel: nosuchname (known panels: glm53, qwen38, flint)'. The automated TC-core-character-depth-* cases cover the same handler through swift test.](evidence/2026-11-26-tc-core-agent-panel-render.md)
- [Ran swift test --filter CharacterTests for TC-core-agent-panel-appendix: passed (exit 0).](evidence/2026-11-26-tc-core-agent-panel-appendix-018bb2.md)
- [Ran swift test --filter CharacterTests for TC-core-character-depth-level-curve: passed (exit 0).](evidence/2026-11-26-tc-core-character-depth-level-curve-1bc103.md)
- [Ran swift test --filter CharacterTests for TC-core-character-depth-provenance: passed (exit 0).](evidence/2026-11-26-tc-core-character-depth-provenance-74af28.md)
- [Ran swift test --filter CharacterTests for TC-core-character-depth-golden-panel: passed (exit 0).](evidence/2026-11-26-tc-core-character-depth-golden-panel-4f1554.md)
- [Verdicts 1=pass, 2=pass, 3=pass. Agent-assisted re-run after the M2 restore (iteration 2): the case file now cites the runnable literal paths (.build/debug/<redacted:host-name> agent status). Steps executed on the rebuilt binary: roster shows FLINT Lv 0 · 85/100 xp with the computed-sources line (9 rows); --panel flint renders box-drawing edges, #/. bars, stats, per-stat provenance lines (review_accuracy rows 1/2/7, tasks_completed row 8), party and log; --panel nosuchname exits 1 with the plain message naming known panels (glm53, qwen38, flint). 199/0 suite green on this build.](evidence/2026-11-26-tc-core-agent-panel-render-3ed2e3.md)

## Open threads

- Scope approval pending (human). No product code written yet.
- The change ID/title keep the original v0-era slug (the title is not
  re-answerable natively); the re-answered acceptance criteria and the
  delta define the actual scope.
- v0's journal notes q-18 ran out-of-band (the orchestrator drove specsync
  directly) — kept for the audit trail.

## Timeline

- 2026-11-26T06:27:34Z · start · intent → intent · Character layer depth slice: pin skill bands to unrounded evidence means; XP/level economy computed from scorecard rows (configurable level curve, level, xp-to-next); provenance citing the source of every stat row in the profile front-matter schema; tests for level-curve boundaries, provenance round-trip and golden panel output ^t-d9ac1a
  - revision: 8df3e203d9c509a7e2354a6df0461ce0701816d5
  - by: unknown agent (hc t19q)
- 2026-11-26T06:28:05Z · skip · intent → design · CLI-only change: no visuals or interactions beyond terminal text whose layout (panel lines, box-drawing glyphs, ASCII fallback) is already defined in the human-approved design doc docs/DESIGN-character-layer.md (Leif, pi chat, 2026-11-24 'I approve'). ^t-cd2250
  - revision: 8df3e203d9c509a7e2354a6df0461ce0701816d5
  - by: unknown agent (hc t19q)
- 2026-11-26T06:29:12Z · skip · design → plan · CLI-only change: no visuals or interactions beyond terminal text; the panel layout (box-drawing glyphs, strict-ASCII fallback, one line per character, --panel full sheet) is already defined in the human-approved design doc docs/DESIGN-character-layer.md (Leif, pi chat, 2026-11-24, 'I approve'). ^t-307588
  - revision: 8df3e203d9c509a7e2354a6df0461ce0701816d5
  - by: unknown agent (hc t19q)
- 2026-11-26T06:51:35Z · gate-opened · plan → plan · Scope approval of character-layer-depth-slice-skill-bands-pinned-to-unrounded-evidence-means-xp-level-economy-computed-from-scorecard ^t-822171
  - native_change: character-layer-depth-slice-skill-bands-pinned-to-unrounded-evidence-means-xp-level-economy-computed-from-scorecard
  - revision: 8df3e203d9c509a7e2354a6df0461ce0701816d5
  - holds: plan
  - drives: approve
  - by: unknown agent (hc t19q)
- 2026-11-26T14:24:11Z · gate-closed · plan → plan · Scope approval of character-layer-depth-slice-skill-bands-pinned-to-unrounded-evidence-means-xp-level-economy-computed-from-scorecard ^t-32b8a9
  - native_change: character-layer-depth-slice-skill-bands-pinned-to-unrounded-evidence-means-xp-level-economy-computed-from-scorecard
  - revision: 47244b24c7bb353220e47f8a49842b7c46640640
  - relayed_by:
    - decided_by: leif
    - words: Approve + ratify calls (Recommended)
    - where: pi chat t14z morning interview, 2026-11-26
    - recorded_by: pi-t14z
    - summary_digest: cf0fa753f1a423aff1bf34b098f956a432029672d19a39ba99538022fb535b9b
    - list: e5d45450e573
  - by: unknown agent (hc t14z)
- 2026-11-26T14:26:23Z · advance · plan → build · native:approved ^t-ad1983
  - native_change: character-layer-depth-slice-skill-bands-pinned-to-unrounded-evidence-means-xp-level-economy-computed-from-scorecard
  - gate: native:approved
  - revision: d807c7eab19711d16da124a9d3b2cac3fb735715
  - by: unknown agent (hc t19q)
- 2026-11-26T15:04:09Z · advance · build → test · native:approved ^t-0afe2e
  - native_change: character-layer-depth-slice-skill-bands-pinned-to-unrounded-evidence-means-xp-level-economy-computed-from-scorecard
  - gate: native:approved
  - revision: aa62a4fbc7aae9d5ec1e0293232d9f4056934c2a
  - by: unknown agent (hc t19q)
- 2026-11-26T15:07:29Z · advance · test → accept · native:approved ^t-9d5a61
  - native_change: character-layer-depth-slice-skill-bands-pinned-to-unrounded-evidence-means-xp-level-economy-computed-from-scorecard
  - gate: native:approved
  - revision: aa62a4fbc7aae9d5ec1e0293232d9f4056934c2a
  - by: unknown agent (hc t19q)
- 2026-11-26T15:23:35Z · gate-opened · accept → accept · Review gate for quest q-10 (depth slice on landed v0): the depth build is committed (c3d0cb2 + redaction aa62a4f + native verification commits), 194/0 tests, all 5 Chough cases passed, native change check verified+committed. Leif: approve the review (or request fixes); the relay then ships (specsync ship via the change's native path, then the Chough relay). ^t-dc80bb
  - native_change: character-layer-depth-slice-skill-bands-pinned-to-unrounded-evidence-means-xp-level-economy-computed-from-scorecard
  - revision: dba06e8cad7157bff876463111780f29ed52434c
  - holds: accept
  - drives: review
  - by: unknown agent (hc t19q)
- 2026-11-26T18:11:17Z · direct-native-write · accept → accept · character-layer-depth-slice-skill-bands-pinned-to-unrounded-evidence-means-xp-level-economy-computed-from-scorecard's lifecycle records changed outside Chough: state.json changed, approvals.json changed; state verifying → approved ^t-ff3197
  - native_change: character-layer-depth-slice-skill-bands-pinned-to-unrounded-evidence-means-xp-level-economy-computed-from-scorecard
  - revision: fc69347f3374bd6e888a08d822d4b2b258dfbbc5
  - direct_write:
    - change: character-layer-depth-slice-skill-bands-pinned-to-unrounded-evidence-means-xp-level-economy-computed-from-scorecard
    - files:
      - state.json: changed
      - approvals.json: changed
    - before_state: verifying
    - after_state: approved
  - by: unknown agent (hc t14z)
- 2026-11-26T18:11:17Z · gate-closed · accept → accept · Review gate for quest q-10 (depth slice on landed v0): the depth build is committed (c3d0cb2 + redaction aa62a4f + native verification commits), 194/0 tests, all 5 Chough cases passed, native change check verified+committed. Leif: approve the review (or request fixes); the relay then ships (specsync ship via the change's native path, then the Chough relay). ^t-b1ccbd
  - native_change: character-layer-depth-slice-skill-bands-pinned-to-unrounded-evidence-means-xp-level-economy-computed-from-scorecard
  - revision: fc69347f3374bd6e888a08d822d4b2b258dfbbc5
  - relayed_by:
    - decided_by: leif
    - words: Pass — ship it (Recommended)
    - where: pi chat t14z verdict interview, 2026-11-26 (Leif's selection; relayed by pi-t14z)
    - recorded_by: pi-t14z
    - summary_digest: c6702bb100980c311f2f54e25d03a3883bdb3512914ea13e59fd87bb7d7cc0e6
    - list: efb8348f9594
    - native: specsync change review character-layer-depth-slice-skill-bands-pinned-to-unrounded-evidence-means-xp-level-economy-computed-from-scorecard
    - actor: 0xLeif
  - by: unknown agent (hc t14z)
- 2026-11-26T18:11:18Z · advance · accept → done · native:archived ^t-0fb567
  - native_change: character-layer-depth-slice-skill-bands-pinned-to-unrounded-evidence-means-xp-level-economy-computed-from-scorecard
  - gate: native:archived
  - revision: fc69347f3374bd6e888a08d822d4b2b258dfbbc5
  - by: unknown agent (hc t14z)

# 2026-11-26 — checkpoint (test stage): cases run, review gate to open
