---
change: reconcile-q21-dogfood-with-main-for-0-8-0
artifact: plan
---

# Plan

## Approach

Merge `origin/main` (b27f6fb6, Release 0.7.0) into the local `q21-dogfood` branch, resolving conflicts so main's new surface (hc retirement #158, `tob task` verbs, agent observation/control verbs #157) lands while the five q-21 fixes are preserved. Then add the `runtime` field to the README's seat-shape section (REQ-core-25 names all four fields: `runtime`, `model`, `provider`, `harness`). Bump the version to 0.8.0, run the full suite, rebuild, and install to `~/.local/bin/tob`.

## Out of scope

- The 0.8.0 release itself (tag, changelog finalization, release receipts) — that is q-24-4.
- New features beyond what main already carries; no new quest lines (audit scope discipline).
- The three un-shipped native changes chough named at session close (control-plane, board-renderer, daemon-reap) — ship decisions are Leif's.

## Steps

1. `git fetch origin` and confirm `origin/main` is at b27f6fb6.
2. `git merge origin/main` on `q21-dogfood`; resolve conflicts in the seven files touched on both sides (README.md, Sources/tob/Commands/Harness.swift, specs/core/core.spec.md, specs/core/requirements.md, specs/daemon/requirements.md, Tests/TobKitTests/DaemonTests.swift, Tests/TobKitTests/TobCommandTests.swift): keep main's structure, re-apply each q-21 fix.
3. README: add the `runtime` field to the seat-shape documentation (REQ-core-25).
4. Verify the five q-21 behaviors + hc retirement by hand and by the existing test pins.
5. Bump the version constant to 0.8.0 (single-constant pin TC-core-version-single-constant); update the version-pin case record `.chough/cases/core.version-constant.cases.toml`, whose title/expected hardcode "0.6.0", to expect 0.8.0 (checker finding F5: a .chough/ record path, consistent with convention).
6. `swift test` full suite green; `swift build -c release`; install to `~/.local/bin/tob`; `tob --version` reports 0.8.0.
7. Commit the merge and the README/version records.

## Risks

- Conflict resolution in Harness.swift could drop a q-21 fix or a main-side verb; mitigated by the acceptance criteria listing both sides and the existing test pins.
- The daemon-spawn/collision and control-plane changes already on the branch may interact with main's retired `hc` passthrough; the full suite plus a live `tob agent status` smoke covers it.

## Constraints consulted

- Standing law (q-24): GLM plans via tob quests, chough-forked qwen4 workers execute, receipts via tob, approvals through chough.
- Audit scope discipline (2026-12-21): no new quest lines; ship Act I across q-24..q-29.
- TOB-2: every failure exits non-zero with a plain message — the reconcile must not regress the q-21 exit-code fixes.