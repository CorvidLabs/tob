# Lesson bundle: fair-harness-bench-run-herdr-and-rune-one-at-a-time-on-the-same-model-task-and-timeout-with-a-temporary-seats-file

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Fair harness bench: run Herdr and Rune one at a time on the same model, task and timeout with a temporary seats file; record per-session tok/s, done/elapsed, malformed tool calls; fix the rune tok/s sampler if the session has no per-session rate; report both results and stop before any default switch
- **Kind**: Feature
- **Specs**: core
- **Paths**: Packages/RuneCore/Sources/RuneCore/RuneSession.swift, Sources/TobKit/HerdrHarness.swift, Sources/TobKit/PiSessionUsage.swift, Sources/TobKit/RuneHarness.swift, Tests/TobKitTests/HarnessFakeHcTests.swift, Tests/TobKitTests/PiSessionUsageTests.swift, Tests/TobKitTests/RuneHarnessTests.swift, docs/evidence/harness-bench-2026-12-06-runs, docs/evidence/harness-bench-2026-12-06.md, docs/evidence/records, specs/core/history/fair-harness-bench-run-herdr-and-rune-one-at-a-time-on-the-same-model-task-and-timeout-with-a-temporary-seats-file.md, specs/core/requirements.md, specs/core/core.spec.md
- **Acceptance**: Bench report exists with one row per backend (herdr, rune): done or not, elapsed seconds, tok/s measured from that session itself (not the oMLX machine-wide counter), and whether any malformed tool call occurred. Same model, same task, same timeout, one seat at a time, temporary seats file, the real seats config untouched. If the rune session has no per-session rate, the sampler is fixed first and the report says so.

## Evidence

- Verification commit: `3a79cb942c7e0148ead6aea84ee657ea96f8b980`
- Base commit: `e345ee08155cfedf831132302c5bfacbd6a93050`
- Verified by: `specsync check --spec core`

## From the change's context.md

# Context

Leif wants rune as the default party backend, but only after a fair bench against
Herdr. The 2026-12-06 bench was one short probe on a throwaway seat: Herdr's
~34–39 tok/s came from a live status line, Rune's ~82 tok/s came from the model's
machine-wide generation counter, and another Qwen seat was on the GPU. Those
numbers do not compare anything.

Constraints already fixed by Leif (2026-12-06, typed):

- Same model, same task, same timeout; one seat at a time; nothing else
  generating on that model.
- A temporary seats file; the real `~/.config/tob/tob.toml` is never edited.
- Per-backend record: done or not, elapsed time, tok/s from that session itself,
  malformed tool calls.
- Rune tok/s may not come from oMLX's machine-wide counter. If the rune session
  has no per-session rate, fix the sampler before calling a winner.
- Run Herdr, stop it, then run Rune. Report and stop; the default switch is
  Leif's decision, made later, in chat.

Prior art: the party-conductor change (branch party-harness-driving, HEAD
1ef38e27) already made the conductor launch through the harness backend and gave
`tob party` a one-command backend switch. Rune sessions run pi in a local PTY;
`RuneHarness` lives in TobKit; `PartyDps` is the existing tok/s sampler that
today reads oMLX usage plus per-agent `hc` screen samples — i.e. it has no
per-session rune rate, which is exactly the gap this change closes before the
bench numbers mean anything.

## From the change's testing.md

# Testing

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-core-53 | Bench executed 2026-12-06 with temporary seats files (`TOB_SEATS`), identical model/task/timeout, one seat at a time: herdr then rune, both done, both rows in docs/evidence/harness-bench-2026-12-06.md with session-owned rates (PiSessionUsageSampler over each run's own pi session JSONL, never the oMLX machine-wide counter) and no malformed tool calls. Rune had no per-session rate before the change, so the sampler was fixed first (Sources/TobKit/PiSessionUsage.swift + Tests/TobKitTests/PiSessionUsageTests.swift, 7 tests) and the report says so. The real seats config untouched (md5 e2ae4b3e2db5f0f852e3b78be945b294 before and after). The report ends the change: no default switch. |

- The sampler fix's unit tests pin the cwd-slug rule against pi's real session
  directories, compute the rate from session-owned counters only, keep a
  missing rate missing (nil, never a daily-average fill), pick the run's own
  newest record since the run start, and refuse a missing record.
- Two harness correctness fixes the bench forced carry their own tests:
  `HarnessFakeHcTests.testFakeHcWaitEndedByTheAgentMessageSettlesDone` (herdr
  message settle is done, not a timeout) and
  `RuneHarnessTests.testRealPtyAgentRuntimeLaunchWaitsForBootQuietBeforeDeliveringTheTask`
  (the rune launch task is delivered after boot quiet, real PTY).
- Full suite: `swift test` — 579 tests, 0 failures, 1 skipped (2026-12-06, re-run at HEAD 3197f6a3+ after the glm53 finding A fix).
- `specsync check` exits 0 at ship.

## qwen4 review round (REQUEST CHANGES → reworked)

The first review (dispatched through a rune seat) found: the boot wait could
never see quiet (nothing pumped the PTY — every launch burned its 30 s bound),
the herdr message settle persisted a done even for a mid-turn interruption,
the report's herdr rate was sampled before the final message flushed (205.0 →
150.7 over the complete record), and the sampler had no production call site.
Rework: `RuneSession.pump()` + elapsed assertion (boot quiet in ~3.5 s,
`testRealPtyAgentRuntimeLaunchWaitsForBootQuietBeforeDeliveringTheTask` now
asserts < 15 s), status-aware herdr mapping with a
never-persisted-unobserved test, report corrected, and the sampler's
tob-surface wiring explicitly scoped to the next change (piece 2, unified
`tob agent status`); the bench report's numbers are the sampler's computation
over each complete record.

## Where these lessons go

- `specs/core/context.md`
