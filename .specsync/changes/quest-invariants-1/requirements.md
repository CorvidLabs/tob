---
change: quest-invariants-1
artifact: requirements
---

# Requirements

The quest module spec (specs/quest/quest.spec.md) SHALL carry four invariants:
atomic record writes, the exclusive multi-record lock, quest-as-pointer-record,
and zero built-in worker names (a subquest worker is any configured seat from
the one seats config; `tob agent <name> do quest <id>` refuses an unknown seat
naming the seats file).
