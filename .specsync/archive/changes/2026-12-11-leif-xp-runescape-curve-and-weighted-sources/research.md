---
change: leif-xp-runescape-curve-and-weighted-sources
artifact: research
---

# Research

- Current state (v0.6.0): `tob agent status` shows BONSAI Lv 0 · 0/100, GLM53 Lv 1 · 145/400, GROK Lv 0 · 40/100, QWEN4 Lv 0 · 80/100. Level = `floor(sqrt(xp/100))`; witnessed completion 40, review 15, usage 2 capped at 20/day — all fixed in the binary.
- Under the classic default: Bonsai L1 (0 xp), Qwen4 L1 (80, next 83), Grok L1 (40), GLM53 L2 (145, next 174) — hard workers move first.
- The classic-curve thresholds are the canonical ones (L2 83 … L99 13,034,431); verified by direct summation of the formula before pinning.
- Scorecard rows already carry a per-row `confidence` object (0–100); ledger events do not. The flint extract's 85 XP must survive: confidence scaling therefore applies to ledger change awards only, never to the scorecard proxy rows, and confidence-less ledger events keep the full award.
- oMLX exposes per-model request counts per range (`GET /admin/api/usage?range=today`, `models[].requests`, `models[].model_id`) — the seat attribution comes from the team roster's unique member→model-id mapping; a shared model id pays nobody (the task's "shared model total pays no seat").
- The party table (REQ-core-54) already samples per-seat own-session tok/s and marks borrowed rates as absent — exactly the honesty the tokens-per-second source needs.
- Prior lessons honored: XP display-only (REQ-core-38's cast test), parse-derived usage keys (REQ-core-41's flag-position pins), independent per-source degradation (REQ-core-62), review-report examples are guesses until pinned against the implementation.
