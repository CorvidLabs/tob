---
change: tobkittests-withenv-restores-the-full-prior-environment-a-previously-unset-key-comes-back-unset-and-the-empty-roster
artifact: context
---

# Context

## What led here

The q13 change (`tob agent status`: the empty-roster pointer names the seats path
actually resolved) reported this test-infrastructure bug instead of fixing it, out
of its own scope — see
`.specsync/archive/changes/2026-12-11-tob-agent-status-empty-roster-message-names-the-seats-path-actually-resolved-tob-seats-tob-config-home-not-the/testing.md`,
"Test-isolation note (found while pinning, pre-existing, NOT fixed here)":

`Tests/TobKitTests/CharacterTests.swift`'s private `withEnv(_:)` saved the prior
value of every variable it touches with

```swift
var saved: [String: String?] = [:]
saved[name] = getenv(name).map { String(cString: $0) }
```

For a variable that was **unset** before the call the right-hand side is `nil`,
and assigning `nil` to a `[String: String?]` subscript **removes the key** instead
of storing an "unset" marker. The restore loop never sees that key and never
`unsetenv`s it, so the test's value stays in the process environment and leaks
into every later test in the same xctest process. The suite passes today only
because most handler tests overwrite the same keys (`TOB_SEATS`, `TOB_CONFIG_HOME`,
`LC_ALL`) in a lucky order, and
`testAgentStatusNonUTF8LocaleFallsBackToAscii` passes by accident: its panel
section leaks a populated flint seats file into its own roster section.

q13 worked around the gap locally with a `withEnvRestored` helper in
CharacterTests (snapshot set values and previously-unset names, restore both). That
workaround is the shape this change generalises into `withEnv` itself.

## What the isolation fix exposed

With the leak closed, the roster section of
`testAgentStatusNonUTF8LocaleFallsBackToAscii` is genuinely empty under
`LC_ALL=C` (no seats file at the overridden config home), so its whole output is
the REQ-core-27 empty-roster pointer — which
`Sources/tob/Commands/AgentStatus.swift` printed with a raw em dash. The panel and
roster lines next to it already degrade to ASCII when the terminal is not UTF-8
(`ascii || !localeIsUTF8(env)` → `CharacterPanelRenderer.asciiify`), the code citing
REQ-core-27 for that rule; the pointer did not. That is the latent product finding
q13 also reported, and this change fixes it so the suite is green under honest
isolation. No requirement's text states the ASCII rule, so no canonical text
changes.

## Constraints and decisions

- The defective helper is copied privately in five test files: `CharacterTests`,
  `EvidenceLedgerTests`, `PartyCastTests`, `OnboardLiveTests`, `OnboardTests`. The
  leak is process-wide, so fixing only CharacterTests would leave the same defect
  live in the other four; all five get the same corrected restore. No shared helper
  type is introduced — the fix stays inside the existing private helpers, so no
  call site changes.
- The helper keeps its closure-based shape (`withEnv(_ vars: [String: String?],
  _ body: …)`); only the save/restore internals change.
- Restore is EXACT, in both directions: a key that had a value comes back with that
  value (even when the body cleared it for the duration of the call), and a key
  that was unset comes back unset.
- `withEnvRestored` in CharacterTests becomes redundant and is removed; its two
  call sites call `withEnv` directly.
- Bug proven red first: the two leak pins were run against the unfixed helper and
  failed (recorded in `testing.md`).

## Provenance of the change record

The first draft of this change was created with `Tests/TobKitTests` only, before
the exposure above was observed. It was never approved and its workspace was
removed; this change is the same work with the exposure included. Recorded here so
a reader of `.specsync` history is not left guessing where the narrower id went.
