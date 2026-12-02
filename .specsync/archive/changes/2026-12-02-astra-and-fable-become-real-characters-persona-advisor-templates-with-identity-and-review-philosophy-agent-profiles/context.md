---
change: astra-and-fable-become-real-characters-persona-advisor-templates-with-identity-and-review-philosophy-agent-profiles
artifact: context
---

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
