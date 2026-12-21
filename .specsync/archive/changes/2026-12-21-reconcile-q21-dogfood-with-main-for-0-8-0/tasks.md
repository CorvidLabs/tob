---
change: reconcile-q21-dogfood-with-main-for-0-8-0
artifact: tasks
---

# Tasks

1. Merge origin/main b27f6fb6 into q21-dogfood, resolving the seven two-sided files (worker: qwen4).
2. README seat shape: add the `runtime` field (worker: qwen4).
3. Version bump to 0.8.0 in Sources/TobKit/TobKit.swift + update the version-pin case record .chough/cases/core.version-constant.cases.toml (hardcodes 0.6.0) (worker: qwen4).
4. Full `swift test` suite green; release build; install to `~/.local/bin/tob`; verify `tob --version` (worker: qwen4, build via tob task run).
5. Live smoke: `tob agent status`, `tob quest list`, `tob providers test omlx` on the installed binary (orchestrator verify).