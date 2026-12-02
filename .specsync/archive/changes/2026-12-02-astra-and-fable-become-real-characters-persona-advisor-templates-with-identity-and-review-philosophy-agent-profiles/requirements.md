---
change: astra-and-fable-become-real-characters-persona-advisor-templates-with-identity-and-review-philosophy-agent-profiles
artifact: requirements
---

# Requirements

R1 (persona advisor templates): herdr-templates/astra-advisor.md and
fable-advisor.md SHALL carry each character's identity, review philosophy and
voice, and SHALL be the templates the council fan-out spawns for those seats;
the advisor's own name SHALL appear in its system prompt. The underlying
model binding stays in the seats config (astra→qwen38 model, fable→glm53
model).

R2 (profiles): agents/astra/profile.md and agents/fable/profile.md SHALL
exist in the model-team profile format (front matter with author_model,
family, role, sources, agent_review, human_review; body: who I am, how I
review, verdict history), written by the model itself and human-reviewed by
Leif before adoption.

R3 (council memory): each advisor SHALL have a memory file (one per seat,
tob-owned store, e.g. ~/.local/share/tob/advisors/<seat>/memory.md) that the
council convening prompt loads and the advisor's final verdict appends to;
round N's prompt includes round N-1's verdict lines so continuity is real.
Memory files are readable and never the XP source of truth — the ledger is.

R4 (panel truth): the character panel's log line for astra/fable SHALL render
their delivered verdicts from the ledger (review rows for their seat) instead
of "no recorded activity"; XP and skills SHALL accrue to the advisor
characters from their real verdict rows via the same computation as every
other seat.

R5 (grok parity): the grok advisor SHALL get the same structure — a grok CLI
agent definition carrying the persona, a profile, and the same memory file
contract — so all three advisor families are characters the same way.

Satisfies TOB-1 (readable output) and the character-layer design §3/§5.
