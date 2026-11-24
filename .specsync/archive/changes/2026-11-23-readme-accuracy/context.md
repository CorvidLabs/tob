---
change: readme-accuracy
artifact: context
---

# Context

Leif asked for a README accuracy pass after spotting struck-through
sections. Found: one strikethrough (the not-forwarded note under
`tob hc`); a stale claim that `image list-models` "still says otherwise;
that's being fixed in #22" (issue #22 is closed — `list-models` prints
`installed: yes/no` per model today); `tob quest` absent from the
subcommand list although it shipped in 0.3.1 (docs/QUEST.md exists,
Sources/TobKit/Quest.swift exists); and a stale "after today's tests
(#23)" in the model-orchestra section. The layout list also misses
Quest.swift, ComfyUI.swift and Dashboard.swift under Sources/TobKit.
