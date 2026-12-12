---
change: tob-agent-status-and-tob-agents-render-through-the-shared-board-renderer-s-vocabulary-state-glyphs-with-text-labels
artifact: plan
---

# Plan

## Approach

# Plan

## Approach
Red-first: pin the current agent surfaces' vocabulary gaps (failing tests naming
the shared glyph+label expectation), then wire BoardStatus/BoardRenderer into
AgentStatus and AgentsCommand rendering. Chough session 2026-12-12-tob18-agent-vocabulary;
delta REQ-core-board-4 already drafted by the orchestrator.

## Out of scope
Dashboard (q-18-4); quest list (done); any JSON schema change; XP math.

## Steps
1. Read the session Run: line; write failing pins for glyph+label, no-escapes,
   byte-stability on both commands.
2. Implement adoption; keep JSON keys/fields and exit codes identical.
3. Full suite + lint; evidence rows; commit (no push).

## Risks
AgentStatus renders states not in BoardStatus (e.g. unknown seats) — map honestly,
never invent a glyph; label must carry the meaning.

## Constraints consulted
specs/core/requirements.md REQ-core-board-1/2/3; .auto-style quiet-window rules n/a.
