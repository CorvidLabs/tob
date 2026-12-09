---
change: tob-harness-run-on-a-herdr-template-launch-when-the-launched-terminal-is-blocked-on-pi-s-trust-project-folder
artifact: context
---

# Context

Live-found 2026-12-07 dispatching the bench-kit worker (t1r9,
qwen-coder-worker, Qwen3-Coder-Next-80B, fresh clone at
/private/tmp/tob-benchkit/clone): pi showed its Trust-project-folder dialog,
the terminal went blocked (permission), and the worker spent its first turn
answering the dialog itself - the task text never arrived. The harness left
the seat blocked with no honest failure. Leif approved the fix ("Yes").
