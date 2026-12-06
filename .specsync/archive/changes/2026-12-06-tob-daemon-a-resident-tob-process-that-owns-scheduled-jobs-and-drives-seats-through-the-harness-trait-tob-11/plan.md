---
change: tob-daemon-a-resident-tob-process-that-owns-scheduled-jobs-and-drives-seats-through-the-harness-trait-tob-11
artifact: plan
---

# Plan

## Approach

1. `TobKit/Daemon.swift`: a `DaemonJob` config type (name, seat, schedule
   `daily@HH:MM`, cwd, task), a pure `DaemonScheduler` (given now + last-run
   state, decide which jobs are due, incl. missed-run catch-up), and a
   `Daemon` runner that takes the `Harness` trait plus a log/state sink, so
   tests drive the real runner with a stub harness. Lock file
   `.local/state/tob/daemon.lock` under the user's home with PID; stale lock (>24h) is reclaimed.
2. `tob/Commands/Daemon.swift`: `tob daemon` (default run loop, 30s tick),
   `--once`, `status` (job table + last run from
   `.local/state/tob/daemon-state.json` under the user's home). Wired into `Tob.swift`.
3. Seat resolution reuses the existing seat/config loader; a job naming an
   unknown seat fails loudly before any spawn.
4. `specs/daemon/daemon.spec.md` files list filled with the new sources;
   requirements recorded in the delta.
5. Tests (`Tests/TobKitTests/DaemonTests.swift`): scheduler due/missed logic,
   config parsing/refusals, runner end-to-end against a stub harness, lock
   refusal. Real command handler tested with a temp config (TOB-9).

## Out of scope

- Interval/cron-expression schedules (daily@HH:MM only; extend later).
- Job dependencies, retries, backoff.
- Any Notion-specific logic in tob — the Notion job is just config + task text.
- launchd plist installation (host-side, not tob code).

## Steps

1. Scaffold `TobKit/Daemon.swift` (DaemonJob, DaemonScheduler, Daemon runner) and a stub harness in tests; `swift build`.
2. `tob/Commands/Daemon.swift` + wire into `Tob.swift`; `--once`, `status`, default run loop.
3. `DaemonTests.swift`: scheduler due/missed cases, config refusals, runner vs stub harness, lock refusal; temp-config handler test.
4. `swift test` green; fill spec files list; changelog/version bump per repo convention.
5. Host-side (not in this change): launchd plist + the Notion job config entry.

## Risks

- First resident process in tob: a hung `hc wait` could block the loop forever. Mitigation: per-job wait timeout (default 3600s) recorded as a failed run, loop keeps ticking.
- Missed-run catch-up could fire many jobs at once after a long sleep. Mitigation: due jobs run sequentially, one at a time.
- Lock left behind after a crash. Mitigation: 24h stale reclaim + PID check.

## Constraints consulted

- TOB-2/TOB-6 (stable output, loud failures), TOB-4 (no secrets), TOB-7 (Swift first), TOB-8 (one command per job), TOB-9 (test real paths) from hi/tob.md.
- Existing `Harness` trait and `HerdrHarness` backend (Sources/TobKit/Harness.swift, HerdrHarness.swift); seat config loader (`[seats.<name>]` in tob.toml).
- specs/core/core.spec.md owns Sources/TobKit/Harness.swift and Sources/tob/Tob.swift.
