---
change: reconcile-q21-dogfood-with-main-for-0-8-0
artifact: context
---

# Context

The 2026-12-21 tob audit (Leif-aligned, relayed by t1x6 to the platform seat) found the installed tob 0.7.0 (`main` b27f6fb6) lacks the five q-21 dogfood fixes, which live only on the local `q21-dogfood` branch — and that branch lacks main's hc retirement (#158), `tob task` verbs, and the new agent observation/control verbs (#157). The audit orders a reconcile, a README seat-shape `runtime` field (REQ-core-25 already mandates it; the README omits it), a rebuild/install as 0.8.0, and closing q-21. Registered as q-24-6; blocks q-24-4 (ship tob 0.8).

Constraints a mid-flight session needs: this is a Chough repo — no product edit before the scope gate opens and Leif approves in chat; the worker runs in this same checkout (`/Users/tob/Development/_tob`, branch `q21-dogfood`) after the records commit; conflict resolution must preserve both main's new verbs and the five q-21 fixes (the acceptance criteria enumerate both). Seven files are touched on both sides of the merge, so real conflicts are expected.