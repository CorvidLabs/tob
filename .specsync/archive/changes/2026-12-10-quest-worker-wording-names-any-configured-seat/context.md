---
change: quest-worker-wording-names-any-configured-seat
artifact: context
---

# Context

Grok dogfood round 4 flagged REQ-core-18 as stale. Worker bonsai (t1sr,
2026-12-10) verified with evidence: the spec's worker clause says
"qwen, flint, or none" while the shipped surface (Sources/tob/Commands/
Quest.swift:85 help, Sources/TobKit/Quest.swift:18) says "a seats-config
seat name, e.g. qwen | bonsai | none" — any configured seat; flint is
retired. Bonsai correctly refused to hand-edit the spec (the approval must
apply the delta); this change is the delta.
