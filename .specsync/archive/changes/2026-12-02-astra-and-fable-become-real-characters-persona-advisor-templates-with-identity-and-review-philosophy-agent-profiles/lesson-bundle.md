# Lesson bundle: astra-and-fable-become-real-characters-persona-advisor-templates-with-identity-and-review-philosophy-agent-profiles

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Astra and fable become real characters: persona advisor templates with identity and review philosophy, agent profiles with verdict history linked into the character panel, and council memory so round two remembers round one (grok's --agent definitions are the pattern)
- **Kind**: Feature
- **Specs**: core
- **Paths**: agents/INDEX.md, agents/astra/profile.md, agents/fable/profile.md, agents/grok/profile.md, herdr-templates/astra-advisor.md, herdr-templates/fable-advisor.md, herdr-templates/grok-advisor.md, Sources/TobKit/Council.swift, Sources/tob/Tob.swift, Tests/TobKitTests/CouncilMemoryTests.swift, Tests/TobKitTests/TobCommandTests.swift
- **Acceptance**: astra and fable each have a persona advisor template (identity, review philosophy, voice) used at every council round so the advisor knows who it is; each has an agents/<name>/profile.md like the model-team profiles, linked into the character panel so astra/fable's log lines show their delivered verdicts instead of 'no recorded activity'; a council memory file (one per advisor) records prior round verdicts and is loaded into the convening prompt so round two sees round one's answers; xp and skills accrue to the advisor characters from their real verdict rows; grok gets the same structure via its cli agent definition; persona text is written by the models themselves and reviewed by the human per the profile convention

## Evidence

- Verification commit: `09259faa5b2a81e0467a1979dcc486718046ee91`
- Base commit: `e356378b6adc4d482f3e82ce181f252acdc34568`
- Verified by: `specsync check --spec core`

## From the change's context.md

# Context

## What led here

Leif, 2026-11-30: "Why is astra and fable not really astra and fable." The
honest audit: ASTRA is the qwen38-reviewer template running on the Qwen model;
FABLE is the glm53-reviewer template on GLM. Neither persona appears in any
system prompt; the only identity is the seat name and the verdict-file
directory. Each council round they are reborn as strangers — no memory of
prior rounds, no persona continuity, and the character panel honestly shows
"no recorded activity" for seats that delivered five verdicts. Grok, by
contrast, arrived with the grok CLI's real agent definitions (--agent NAME).
The models DO have written identities (agents/qwen38/profile.md et al., the
model-team convention) — astra/fable predate that convention's application to
advisor seats. Leif approved drafting this change ("Yes").

## Constraints

- Persona text is written by the models themselves and human-reviewed, per the
  profile convention (human_review field, Leif approved qwen38's 2026-11-24).
- No silent behavior change to the model team: qwen38/glm53/flint templates
  stay; the advisor personas wrap the same models.
- XP stays display-only; advisor XP accrues from real ledger rows only.
- Council memory is a file the convening prompt loads — no hidden state, the
  witness chain stays the source of truth.

## From the change's testing.md

# Testing

- Unit: council memory load/append/cap round-trip; panel log line renders
  advisor verdicts from ledger rows; persona template is selected for the
  advisor seats at cast time.
- Real path: convene a two-round council; round 2's prompt contains round 1's
  verdict lines; both advisors' panels show their verdict history afterward.
- Golden panels: advisor log lines appear; existing panels byte-stable
  elsewhere.

## Where these lessons go

- `specs/core/context.md`
