---
change: retire-the-astra-and-fable-advisor-seats-req-core-45-names-the-active-advisor-seats-instead-of-the-fixed-trio-astra-gpt
artifact: plan
---

# Plan

## Approach

Edit REQ-core-45's seat enumeration; note the retirement in agents/INDEX.md;
fix grok-advisor prose. Ship in PR #79's branch so the template removal and
the requirement change land together.

## Out of scope

- Re-creating the seats if the GPT/Claude subscriptions return (Leif's call).
- Any product code change.

## Steps

1. Modify REQ-core-45; edit INDEX + grok prose.
2. check --commit; review; ship; merge #79.

## Risks

- A future round treating agents/astra|fable as live — mitigated by the
  retired note.

## Constraints Consulted

- Leif verbatim: "Just remove them? Let's just use local and grok" (2026-12-04).
- corvid-agent's #79 review (the REQ conflict blocker).
