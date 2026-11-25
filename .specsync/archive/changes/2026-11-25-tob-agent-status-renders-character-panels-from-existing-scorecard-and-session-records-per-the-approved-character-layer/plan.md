---
change: tob-agent-status-renders-character-panels-from-existing-scorecard-and-session-records-per-the-approved-character-layer
artifact: plan
---

# Plan

## Approach

One new pure module plus one command, exactly the shape of the approved
design's implementation slice (§8): `Sources/TobKit/Character.swift` holds
the evidence queries and the XP math (pure, testable), and
`Sources/tob/Tob.swift` gains an `agent` group with a `status` subcommand
(roster, `--panel`, `--json`), registered per the existing
`Omlx` → `OmlxStatus` pattern. The scorecard JSONL schema is the adapter
contract (design §10): the decoder is tolerant (null/absent score fields,
unknown extra fields) so old rows keep computing identical values.

Computation (R1–R4), per the approved design, is a pure function:
scorecard rows + roster + quest records → `CharacterState`
(level, xp, xp_next, skills with row counts and cap annotations, stats,
provenance lists, sources, computed timestamp). Rendering (R5–R9) is a
separate pure function: `CharacterState` + party + terminal capability →
lines. The command wires file reads to the pure core, so tests can call the
real computation on the real scorecard file (TOB-9) and the real CLI path
through the real handler.

Party line: read-only over the quest store records (`<id>/quest.md`,
`<id>/subquests/*.md`) already defined by REQ-core-18; reuse
`TobKit`'s quest record reading where the public API allows a read-only
list, otherwise parse the small markdown records directly (they are a
stable, documented format).

## Out of scope

- The evidence ledger (design §6) and every award kind that needs it or a
  gate record: design acceptance 60, confirmation 25, tests-green 30,
  bug-found 50, rook 80, −100 gate violation and level freeze.
- Any write to `~/.local/share/tob/characters/` and the `tob agent update`
  writer command (the design's separate writer slice).
- `--explain <stat>` (design §6).
- Live harness/herdr state (the panel is offline by design, §5).
- Guilds, the roster heatmap page, rook matches.
- Scanning other repositories' `.chough/` stores: a scorecard row's `repo`
  label is not resolvable to a local path in v0; the row's `scores.chough`
  field is the scorecard adapter's stand-in for the chough session record
  (R2), exactly as the design appendix counts Flint (chough-10 row earns
  nothing, chough-60 row earns 40). The ledger slice replaces the stand-in
  with the real ledger check.
- Characters beyond the seated three (glm53, qwen38, flint); retired models
  (inkling2, gemma) are not rostered.

## Steps

1. `Character.swift`: `ScorecardRow` decoder (tolerant) + `CharacterState`
   computation: awards → xp, level formula, skill means/bands/caps, stats,
   provenance, sources.
2. Roster definitions (glm53, qwen38, flint: display name, glyph, model id,
   quest-worker mapping) and party resolution over quest store records.
3. Renderer: roster line, `--panel` sheet (design §5 layout), bars,
   ASCII-fallback mode, ⚠ staleness marker from an optional read-only
   stored-block check.
4. `agent status` command in `Tob.swift` (`--panel <name>`, `--json`,
   `--scorecard <path>` repeatable, default `~/Development/_tob/docs/evidence/flint-scores.jsonl`);
   error paths per TOB-6.
5. `Character.swift` added to the core module's file list
   (`specs/core/core.spec.md` `files:` front matter, direct at definition
   time per the fix-19 / release-0-3-1 precedent).
6. Tests (see testing.md), real path over the real scorecard file.
7. Docs: design doc §8 status note, README command reference, changelog.d
   entry.

## Risks

- The default scorecard path is outside the repo (user-level evidence).
  Missing/unreadable file → plain non-zero error naming the path and
  `--scorecard` (TOB-6); the committed extract remains as the in-repo
  reference the design cites.
- The chough ≥ 50 completion stand-in is a v0 approximation of the ledger
  rule; it is documented in the requirements (R2) and the panel's source
  note, and the ledger slice is where it gets replaced.
- Quest worker vocabulary is `qwen|flint|none` (REQ-core-18): glm53 can
  never be an assigned worker in v0, so its party line is `party: none` —
  honest, not a bug.
- Emoji glyph widths vary across terminals; the design's panels are
  line-based sections, not aligned columns, so glyph width does not break
  layout.

## Constraints consulted

- Approved design `docs/DESIGN-character-layer.md` (Leif's gate
  2026-11-24 "I approve"): §1 one rule, §3 block shape, §4 XP/level/skill
  rules, §5 panel + parties + offline, §6 provenance, §8 slice shape,
  appendix worked example (the acceptance numbers).
- TOB-1/2/6/7/8/9 (session criteria; TOB-4 honoured — the scorecard carries
  no secrets and none are read).
- REQ-core-1 (subcommand list), REQ-core-18 (quest records format), the
  fix-19 / release-0-3-1 front-matter precedent.
