---
change: migrate-the-tob-hc-residue-in-house-tooling
artifact: tasks
---

# Tasks

- [x] `chough next --environment local` run before the first edit; active
      session 2026-12-17-q-14-3 (change
      retire-the-raw-hc-passthrough-tob-15-… verified).
- [x] Native change created (`chough change new`, id
      `migrate-the-tob-hc-residue-in-house-tooling`) with the three paths
      declared before any edit; interview questions answered.
- [x] Real shape of `tob agents --json` verified against
      `.build/debug/tob agents --json` (top-level `agents` array; fields
      `address`, `finished`, `name`, `source`, `state`; live sessions only
      without `--all`).
- [x] `scripts/live-suite.sh`: lines 148 and 238 repointed from
      `tob hc -- ls --json` to `tob agents --json`; the jq filter adapted
      (`.terminals[]?` → `.agents[]?`); the two comments describing the
      count source updated.
- [x] `fledge.toml`: the `[tasks.hc]` lane block deleted; the section comment
      updated to state that no subcommand is forwarded.
- [x] `Tests/TobKitTests/LiveSuiteSmokeTests.swift`: the fake `tob` drops the
      `hc` case and gains an `agents` case returning the real `--json` shape;
      two new tests added (args-log pin: `agents --json` present, `hc -- ls`
      absent; expression pin: counts the agents shape, tolerates the legacy
      terminals shape).
- [x] Grep for other `tob hc` references in scripts/ and fledge.toml: none
      remain (the only other citations in the repo are historical records,
      spec text, and out-of-repo docs — reported in the report).
- [x] Checks with real exit codes: `swift build` 0; full `swift test` 0 (0
      failures); `fledge run lint` 0 ("lint: clean"); the live-suite count
      pipeline run manually against the built binary (0 untagged, 1 tagged).
- [x] New tests verified to fail without the script change (script stashed,
      `swift test --filter LiveSuiteSmokeTests` exit 1) and pass with it.
- [x] `chough change ready` clean; `chough change check --no-commit` green.
