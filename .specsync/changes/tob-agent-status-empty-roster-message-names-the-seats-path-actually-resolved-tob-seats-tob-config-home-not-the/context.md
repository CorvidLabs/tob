---
change: tob-agent-status-empty-roster-message-names-the-seats-path-actually-resolved-tob-seats-tob-config-home-not-the
artifact: context
---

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
