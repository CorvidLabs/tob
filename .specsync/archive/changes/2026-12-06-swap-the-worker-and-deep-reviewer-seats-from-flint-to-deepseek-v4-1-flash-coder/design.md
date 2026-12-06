---
change: swap-the-worker-and-deep-reviewer-seats-from-flint-to-deepseek-v4-1-flash-coder
artifact: design
---

# Design

One swap, mechanical: the seatsTemplate constants (Onboard.swift) gain a
deepseek worker seat and the Qwen4 model id; every shipped example and roster
that named flint-worker, flint-reviewer or flint-oQ4e renames to the DeepSeek
equivalents; the flint template files leave both template directories. No new
abstractions; the delta only updates REQ-core-43's roster sentence and adds
the swap's acceptance criteria.
