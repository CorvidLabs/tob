---
change: astra-and-fable-become-real-characters-persona-advisor-templates-with-identity-and-review-philosophy-agent-profiles
artifact: plan
---

# Plan

## Approach

Identity first, wiring second. The models write their own personas and
profiles (the convention that produced the model-team profiles), Leif reviews
them, then the council fan-out and the character panel are wired to the new
artifacts. Nothing about the witness chain changes — memory and profiles are
presentation and continuity, the ledger stays the XP source of truth.

## Out of scope

- Changing qwen38/glm53/flint model-team templates or their behavior.
- Any XP award-size or display-only change.
- Grok's trust-dialog pre-warming (a council-round operational detail).
- Cross-seat memory sharing (each advisor's memory is its own).

## Steps

1. astra writes her persona template + profile; fable writes his; Leif
   reviews both (the human_review gate).
2. herdr-templates/astra-advisor.md + fable-advisor.md replace the stock
   reviewer templates on the advisor seats; grok gets its --agent definition.
3. Council memory: tob council party loads each advisor's memory file into
   the convening prompt and appends the verdict to it after collection.
4. Panel wiring: advisor characters' log/XP/skills render from their ledger
   rows (the scorecard backfill pattern, per-seat default resolution).
5. Tests: memory load/append round-trip, panel rendering from advisor rows,
   template presence per seat.

## Risks

- Persona drift: personas written by models could drift over rewrites —
  profiles are human-reviewed once and versioned in git.
- Memory growth unbounded — cap the memory file at the last N rounds with a
  rollup line, honestly labeled.
- The panel's per-seat scorecard default (hardcoded flint path) is a known
  v0.4.1 fix; this change depends on that landing first or lands the same
  per-seat resolution itself.

## Constraints consulted

- Leif's approval to draft ("Yes", 2026-11-30) and the character-layer design
  §3/§5 (profiles, panel).
- The profile convention: model-authored, human-reviewed (qwen38 profile,
  Leif approved 2026-11-24).
- TOB-5 (advisor seats stay explicitly configured), the witness chain as XP
  source of truth.
