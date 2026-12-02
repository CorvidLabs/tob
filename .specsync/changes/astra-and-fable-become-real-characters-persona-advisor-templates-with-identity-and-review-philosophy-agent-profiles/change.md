---
id: astra-and-fable-become-real-characters-persona-advisor-templates-with-identity-and-review-philosophy-agent-profiles
state: verifying
type: feature
base_commit: e356378b6adc4d482f3e82ce181f252acdc34568
---

# Astra and fable become real characters: persona advisor templates with identity and review philosophy, agent profiles with verdict history linked into the character panel, and council memory so round two remembers round one (grok's --agent definitions are the pattern)

## Intent

astra and fable become real characters: persona advisor templates with identity and review philosophy, agent profiles with verdict history linked into the character panel, and council memory so round two remembers round one (grok's --agent definitions are the pattern)

## Affected Canonical Specs

- `core`

## Acceptance Criteria

- astra and fable each have a persona advisor template (identity, review philosophy, voice) used at every council round so the advisor knows who it is; each has an agents/<name>/profile.md like the model-team profiles, linked into the character panel so astra/fable's log lines show their delivered verdicts instead of 'no recorded activity'; a council memory file (one per advisor) records prior round verdicts and is loaded into the convening prompt so round two sees round one's answers; xp and skills accrue to the advisor characters from their real verdict rows; grok gets the same structure via its cli agent definition; persona text is written by the models themselves and reviewed by the human per the profile convention

## No-spec Rationale

Not applicable
