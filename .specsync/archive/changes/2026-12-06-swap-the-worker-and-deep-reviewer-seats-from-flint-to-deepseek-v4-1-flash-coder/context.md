---
change: swap-the-worker-and-deep-reviewer-seats-from-flint-to-deepseek-v4-1-flash-coder
artifact: context
---

# Context

Leif's order (2026-12-06): replace and remove Flint. Both Flint builds are
unloaded and deleted from oMLX; DeepSeek V4.1 Flash Coder is loaded and proved
itself on two live worker tasks (verified by diff and tests, cross-family
review pass). The shipped seats template, help text, dashboard roster and
current-seat docs still name Flint, so a fresh `tob onboard` would write a
seat pointing at a removed model. This change moves the shipped surface to
DeepSeek and Qwen4 and retires the flint templates.

Constraints: historical and evidence records (bakeoffs, scores, review
front-matter) stay as records; the delta modifies only REQ-core-43; the quest
worker vocabulary gains deepseek (qwen stays).
