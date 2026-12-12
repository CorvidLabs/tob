---
change: "party-selector-forward-match-unbounded"
date: 2026-12-11
---

corvid-agent (PR #123 round 1): the nearest-start fix made the window two-sided, dropping a session that starts >5s after its terminal back to the borrowed newest-writer rate; fix: the forward match has no upper bound (earliest later wins).
