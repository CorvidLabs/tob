---
change: quest-spec-layout-1
artifact: testing
---

# Testing

Spec-only. Evidence: `grep -n "^#" specs/quest/quest.spec.md` shows the canonical layout (## Public API at l.20 with ### Exported Functions / ### Exported Types at h3, ## Error Cases at its own h2 at l.101); `rg -n "isValidWorker|invalidWorker" specs/quest` matches only invariant 4; tests 326/0 unaffected (spec-only).
