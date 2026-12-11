---
change: tob-agent-status-empty-roster-message-names-the-seats-path-actually-resolved-tob-seats-tob-config-home-not-the
artifact: testing
---

# Testing

## What was run (real numbers, 2026-12-11, local)

- `swift test` (full suite) on the change branch: **747 tests, 1 skipped,
  0 failures** (133 s). Baseline on main @ 7d58d0c: **745 tests, 1 skipped,
  0 failures** — the change adds exactly the two pins below.
- `python3 tools/lint_limits.py`: **clean** (exit 0 — every file under 800
  lines, every function at complexity 15 or under).
- Red/green: with the fix stashed, both new pins FAIL (4 assertion failures —
  the message printed the hardcoded default config-home `tob.toml` while the
  overrides were set); with the fix, both pass.
- Real-binary repro (`.build/debug/tob agent status`, exit 0 in all three):
  - `TOB_SEATS=/tmp/q13-override-seats.toml` (missing file) →
    `no seats configured at /tmp/q13-override-seats.toml — …` (the bug: it
    printed the default before).
  - `TOB_CONFIG_HOME=<temp>` (no TOB_SEATS) →
    `no seats configured at <temp>/tob.toml — …`.
  - no overrides, scratch `HOME` →
    `no seats configured at <home>/.config/tob/tob.toml — …` (default
    behaviour unchanged).

## New pins (Tests/TobKitTests/CharacterTests.swift, real command handler)

- `testAgentStatusEmptyRosterMessageNamesTheSeatsOverridePath` — `TOB_SEATS`
  set to a missing roster file: `tob agent status` exits 0, the empty-roster
  message names the override path, and the hardcoded default never appears.
- `testAgentStatusEmptyRosterMessageNamesTheConfigHomeOverridePath` —
  `TOB_CONFIG_HOME` set and `TOB_SEATS` explicitly unset: the message names
  that config home's `tob.toml`, and the default never appears.
- Existing pins stay green, including the empty-HOME / fresh-machine renders
  and `testAgentStatusNonUTF8LocaleFallsBackToAscii`.

## Test-isolation note (found while pinning, pre-existing, NOT fixed here)

`CharacterTests.withEnv` restores only the variables that already had a value:
`saved[name] = getenv(name).map { … }` stores nothing for a previously-unset
variable (the `[String: String?]` subscript drops the key), so the restore
loop never `unsetenv`s it and the test's value leaks into the next test in the
process. The suite passes today because nearly every handler test overwrites
the same variables; `testAgentStatusNonUTF8LocaleFallsBackToAscii` passes by
accident — its own panel section leaks a populated flint seats file into its
roster section, which keeps the roster (and the output) non-empty/ASCII. The
new tests therefore wrap `withEnv` in `withEnvRestored`, which restores the
exact pre-test state (including previously-unset). Two findings are reported
instead of fixed here (out of this change's scope): the `withEnv` restore gap,
and the empty-roster message's em dash not degrading to ASCII under a non-UTF-8
locale (latent once the roster is genuinely empty under `LC_ALL=C`).
