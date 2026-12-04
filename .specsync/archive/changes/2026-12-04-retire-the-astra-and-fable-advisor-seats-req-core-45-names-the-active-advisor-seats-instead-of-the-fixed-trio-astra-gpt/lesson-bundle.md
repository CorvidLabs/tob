# Lesson bundle: retire-the-astra-and-fable-advisor-seats-req-core-45-names-the-active-advisor-seats-instead-of-the-fixed-trio-astra-gpt

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Retire the astra and fable advisor seats: REQ-core-45 names the active advisor seats instead of the fixed trio; astra (GPT) and fable (Claude) are subscription seats whose auth is not ready — Leif's 2026-12-04 decision: council is local seats + grok
- **Kind**: Refactor
- **Specs**: core
- **Paths**: specs/core/requirements.md, specs/core/core.spec.md, herdr-templates/grok-advisor.md, agents/INDEX.md
- **Acceptance**: REQ-core-45's text names the active advisor seats (grok as the only subscription advisor) with astra/fable marked retired as of 2026-12-04 per Leif's decision; agents/INDEX.md carries a retired note on the astra/fable rows; grok-advisor prose drops the both/several assumption; specsync check passes and the template removal PR #79 merges with the change archived.

## Evidence

- Verification commit: `426d5119b61cdd1bf6f5dae1761cbdcb300a1a44`
- Base commit: `58c144ca1f5a75a421cf35f5f05d7ea6ab7cd692`
- Verified by: `specsync check --spec core`

## From the change's context.md

# Context

corvid-agent's review of PR #79 blocked on the REQ-core-45 conflict. Leif's
correction: astra is GPT and fable is Claude (subscription seats, both auths
not_ready); the config-home template files had drifted to local-model
commands during the auth gap, which is why this morning's verification note
wrongly called them local.

## From the change's design.md

# Design

Records-only. REQ-core-45 keeps every SHALL (persona template, profile,
memory, panel, display-only XP) but the seat enumeration becomes
"each active advisor seat" with the retirement note. agents/INDEX.md rows for
astra/fable gain a retired-2026-12-04 note. grok-advisor.md prose drops the
"both" assumption. The deleted template mirrors are PR #79; the deleted
config-home templates described local models — a drift from their GPT/Claude
intent during the cloud-auth gap, noted in the record.

## From the change's testing.md

# Testing

- specsync check passes (9 specs); no product code touched so the suite is
  unaffected (484/0 at the parent).
- grok-advisor prose greps clean of the astra/fable-as-members claims.

## Where these lessons go

- `specs/core/context.md`
