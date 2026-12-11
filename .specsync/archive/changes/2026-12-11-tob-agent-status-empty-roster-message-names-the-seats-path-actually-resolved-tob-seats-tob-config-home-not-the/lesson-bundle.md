# Lesson bundle: tob-agent-status-empty-roster-message-names-the-seats-path-actually-resolved-tob-seats-tob-config-home-not-the

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Tob agent status empty-roster message names the seats path actually resolved (TOB_SEATS/TOB_CONFIG_HOME), not the hardcoded default
- **Kind**: BugFix
- **Specs**: core
- **Paths**: Sources/tob/Commands/AgentStatus.swift, Tests/TobKitTests/CharacterTests.swift, specs/core/requirements.md, changelog.d
- **Acceptance**: With TOB_SEATS pointing at an empty or missing roster file, 'tob agent status' exits 0 and its empty-roster message names the override path actually consulted, not the hardcoded default; TOB_CONFIG_HOME moves the named default directory the same way; with no override the message names the documented default seats file (tob.toml under the tob config home) exactly as before. Pinned by a real-path test through the real command handler (CharacterTests), plus the existing empty-HOME pin still passing.

## Evidence

- Verification commit: `872fe6a731a0c7d78d69d9c16c509b62f4315bcc`
- Base commit: `7d58d0cd90c5bf03856e5572997790ecc8abdcfb`
- Verified by: `specsync check --spec core`

## From the change's context.md

# Context

Finding 1 (MINOR) of the 2026-12-11 overnight dogfood pass (journal note
`knowledge/journal/2026-12-11-dogfood-tob-scratch-home-e2e.md`, not yet on
this branch): with the roster empty and `TOB_SEATS` (or `TOB_CONFIG_HOME`)
overriding the seats path, `tob agent status` printed the HARDCODED default
path (`SeatsConfig.homeDirectory` + `/tob.toml`) in its empty-roster message
while the code had actually read the overridden file. `tob daemon status`
already prints the overridden path (`DaemonConfig.configFileURL`).

Repro (pre-fix): `TOB_SEATS=<any temp file> tob agent status` with an empty or
missing roster printed "no seats configured at <config-home>/tob.toml — …"
while the roster load (`AgentStatus.characterRoster`) read the override.

Constraints and prior art:

- The one resolution to reuse is `SeatsConfig.seatsFileURL(env:home:)` with
  `home: SeatsConfig.configHome(in: env)`: `TOB_SEATS` wins, else `tob.toml`
  under the `TOB_CONFIG_HOME` config home, else the conventional default. The
  roster load and `DaemonConfig.configFileURL` both use exactly this.
- Exit code stays 0; the pointer wording ("the one seats file (override with
  TOB_SEATS); no characters are configured, so no panel renders") stays; only
  the named path changes.
- REQ-core-27 owns the seats config and the empty-roster pointer, but its
  text never said WHICH path the pointer names — the delta adds that sentence
  and one acceptance criterion. No other requirement covers this message.
- Out of scope: `Sources/tob/Commands/Harness.swift:248` prints a similar
  "no seats configured" line, but that path already names the resolved
  `home.path` passed into it; this change touches only the agent-status
  roster message.

## From the change's testing.md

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

## Where these lessons go

- `specs/core/context.md`
