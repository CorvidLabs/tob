# Lesson bundle: tob-agent-status-and-tob-agents-render-through-the-shared-board-renderer-s-vocabulary-state-glyphs-with-text-labels

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Tob agent status and tob agents render through the shared board renderer's vocabulary: state glyphs with text labels, tree/tabular alignment from BoardRenderer, never color-only, byte-stable plain output
- **Kind**: Feature
- **Specs**: core
- **Paths**: Sources/TobKit/BoardRenderer.swift, Sources/TobKit/AgentsLive.swift, Sources/TobKit/PartyDps.swift, Sources/tob/Commands/AgentStatus.swift, Sources/tob/Commands/AgentsCommand.swift, Tests/TobKitTests/BoardRendererTests.swift, Tests/TobKitTests/TobCommandTests.swift, Tests/TobKitTests/AgentsLiveTests.swift, Tests/TobKitTests/PartyDpsTests.swift
- **Acceptance**: AC1: the party table in tob agent status renders each seat's state with the shared BoardStatus glyph AND its text label (glyph never alone); done/active/waiting/blocked map to the shared vocabulary and unknown state words render the neutral glyph with the raw word as label. AC2: tob agents renders each agent line with the same status vocabulary and glyph+label pairs. AC3: with color disabled (no terminal or NO_COLOR) the output contains no ANSI escape bytes, including the --ascii / C-locale path, which never carries ANSI; with color enabled the same render plus color codes — glyphs, labels and alignment identical. AC4: rendering the same input twice yields byte-identical output; the renderer stays pure (no file/env/terminal I/O); party-table alignment is pinned by golden full-line rows. AC5: behavior beyond the status vocabulary is unchanged: same JSON keys and fields, same exit codes, same error messages; the full test suite passes.

## Evidence

- Verification commit: `42fa3927d56535c27a2686b7b37e1c49b6fbedef`
- Base commit: `b855d6f3e844b01046bf28236c69ce4548385211`
- Verified by: `specsync check --spec core`

## From the change's context.md

# Context

# Context

q-18-3 completes criterion TOB-18's remaining two commands. q-18-1 (PR #148)
delivered the shared renderer (Sources/TobKit/BoardRenderer.swift, BoardStatus
glyphs/labels/color) and wired quest list. This change adopts the same vocabulary
in the agent surfaces. Constraints: renderer purity (REQ-core-board-3), never
color-only, byte-stable renders, JSON/exit codes unchanged. Dead end to respect:
ASCII degradation of emoji glyphs is handled by AgentStatus.asciiify (q-14 lesson).

## From the change's design.md

# Design

# Design

Reuse BoardRenderer/BoardStatus directly; AgentStatus maps its state strings onto
BoardStatus (done/active/waiting/blocked) at the render seam, keeping its own data
model untouched. AgentsCommand's party table takes the same mapping. Color decision
stays at the command layer (colorDecision-style seam like q-18-1).

## From the change's testing.md

# Testing

# Testing

Planned pins (red first): glyph+label pairing on both commands; zero ANSI escapes
when color disabled; byte-identical repeat renders; purity (no I/O in renderer
path); JSON keys unchanged. Full suite before any handoff.

## Evidence (2026-12-12, worker q-18-3)

Red phase (commit c7a9caa, before any source edit):

| Pin | File | Red result |
|---|---|---|
| testAgentsCommandRealRunRendersBoardGlyphsAndLabelPerAgentState | Tests/TobKitTests/TobCommandTests.swift | FAILED — got `● w-one — live (herdr)`, expected `🟢 w-one — live (herdr)` (glyph+label), no `●`, reason/cap lines kept, no ANSI, byte-identical twice |
| testAgentStatusRealRunPartyTableRendersGlyphAndLabelPerState | Tests/TobKitTests/TobCommandTests.swift | FAILED — state cell had no glyph (`🟢 working` / `⬜ idle` pins failed); count line, dash suffixes, no-ANSI, determinism passed |
| testAgentStatusAsciiPartyTableDegradesTheGlyphAndKeepsTheLabel | Tests/TobKitTests/TobCommandTests.swift | FAILED — `- working` pin failed (no degraded glyph yet); label carried through |
| testAgentStatusJSONOutputKeysUnchangedByTheBoardVocabulary | Tests/TobKitTests/TobCommandTests.swift | passed in red (guard: --json keys/exit code unchanged by the vocabulary) |

`swift test --filter` on the 4 pins: Executed 4 tests, with 6 failures, exit 1.

Green phase (implementation commit):

| Check | Command | Result |
|---|---|---|
| Full suite | `swift test` | 810 tests, 0 failures, 1 skipped, exit 0 |
| Lint | `python3 tools/lint_limits.py` | clean, exit 0 |
| New seam pins | BoardRendererTests (3 new: mapping, unknown-state honesty, colorDecision) + TobCommandTests (2 new: report/party-table glyph+label, color, determinism) | all pass |
| Updated old-vocabulary pins | AgentsLiveTests `● t14z — live (herdr)` → `🟢 t14z — live (herdr)`; PartyDpsTests renderPartyTable call site | pass |

Real-path evidence: the pins run the built command through fake `hc` on PATH /
`TOB_HC` with a temp HOME and isolated env — no RPC, no mock server, no daemon.
ASCII degradation verified under LC_ALL=C (q-14 lesson: asciiify maps the glyph
to `-`, the label keeps the meaning).

## Where these lessons go

- `specs/core/context.md`
