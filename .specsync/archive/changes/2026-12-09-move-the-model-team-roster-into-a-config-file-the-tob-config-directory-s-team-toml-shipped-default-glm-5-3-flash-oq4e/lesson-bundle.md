# Lesson bundle: move-the-model-team-roster-into-a-config-file-the-tob-config-directory-s-team-toml-shipped-default-glm-5-3-flash-oq4e

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Move the model-team roster into a config file: the tob config directory's team.toml (shipped default = GLM-5.3-Flash-oQ4e-mtp, Qwen4-35B-A3B-oQ6e-mtp, Ternary-Bonsai-2.5-27B-mlx-2bit with current seats and templates); tob guide models, the dashboard roster, and tob onboard's seatsTemplate read it; fix the stale seatsTemplate (still Flint+Qwen3.8) and remaining straggler references. Seat swaps become config edits, never code PRs (Leif, structured interview 2026-12-08)
- **Kind**: Feature
- **Specs**: core, dashboard, quest
- **Paths**: Sources/TobKit/AgentCommandHarness.swift, Sources/TobKit/Dashboard.swift, Sources/TobKit/Harness.swift, Sources/TobKit/Quest.swift, Sources/TobKit/TeamRoster.swift, Sources/TobKit/TobKit.swift, Sources/tob/Commands/Dashboard.swift, Sources/tob/Commands/Quest.swift, Sources/tob/Onboard.swift, Sources/tob/Tob.swift, Tests/TobKitTests/DashboardTests.swift, Tests/TobKitTests/OnboardLiveTests.swift, Tests/TobKitTests/OnboardTests.swift, Tests/TobKitTests/TeamRosterTests.swift, Tests/TobKitTests/WordingDriftTests.swift, docs/MODELS.md, docs/ONBOARD.md, herdr-templates/, specs/core/, specs/dashboard/, specs/quest/
- **Acceptance**: tob guide models, the dashboard roster and onboard's seatsTemplate render from team.toml (config dir, shipped default written on onboard or first read); a seat swap is a config edit with no code change; no source file hardcodes a seat row; all flint/qwen38 stale references gone from the product surface; swift test green

## Evidence

- Verification commit: `7286ab94fca0e608a2dd200f033811a8a82085c8`
- Base commit: `673ac7551bf9e34781c13e43b6f1f4734da88ade`
- Verified by: `specsync check --spec core --spec dashboard --spec quest`

## From the change's context.md

# Context

The model-team roster is hardcoded in product code in four places:
`orchestraSummary` (TobKit.swift), `dashboardTeam` (Dashboard.swift), the
onboard `seatsTemplate` (Onboard.swift, still seats Flint + Qwen3.8 — stale
since 2026-12-04/06), and scattered references (Character, Quest, Harness and
AgentCommandHarness doc examples). Every seat swap so far has been a code PR:
the DeepSeek swap (#99, closed superseded today), the guide re-seat and the
dashboard re-seat (both shipped 2026-12-08). Leif decided (structured
interview, 2026-12-08) to move the roster to a config file in the tob config
directory, shipped with the current served team as default, so future swaps
are config edits — no code, no PR, no drift between guide, dashboard, onboard
and reality.

Design note: the config file is a documented, re-readable roster; tob never
writes it except `tob onboard` creating the default on a fresh machine. The
dashboard/guide degrade gracefully when the file names a model the local
server does not serve (marked unseated in the render, not silently dropped).

## From the change's design.md

# Design

## TeamRoster (TobKit)

```swift
public struct TeamMember: Codable, Sendable {
    public let key: String      // "glm", "qwen", "bonsai"
    public let label: String    // "GLM-5.3-Flash"
    public let modelID: String  // full served id
    public let seat: String     // display seat line
    public let template: String // herdr template name
    public let role: String     // orchestrator | reviewer | checker | worker | general
}
public struct TeamRoster: Sendable {
    public static let defaultTeam: [TeamMember]  // the served team as of 2026-12-08
    public static func load(configDirectory: URL) -> TeamRoster  // team.toml; missing → default
    public var members: [TeamMember]
}
```

team.toml shape (mirrors tob.toml seats):

```toml
[[member]]
key = "glm"
label = "GLM-5.3-Flash"
modelID = "GLM-5.3-Flash-oQ4e-mtp"
seat = "orchestrator · 2nd review"
template = "glm53-orchestrator"
role = "orchestrator"
```

## Consumers

- `orchestraSummary` renders from `TeamRoster.load(...)`: one line per member
  (seat: model — template …), retired list stays a literal in the file's
  `[meta] retired` string, not code.
- Dashboard: `dashboardTeam` becomes a computed render of the loaded roster;
  scorecard filter derives from `members.map(\.labelPrefix)`; name map from
  modelIDs. Unseated rows render with an "(unseated)" marker.
- Onboard: `seatsTemplate` becomes a function of the loaded roster (writes
  team.toml + tob.toml seats from the same source).

## Testing

- TeamRosterTests: round-trip, missing file → default, malformed row → loud
  refusal (fail closed, like the rest of tob's config handling), unserved
  model → unseated marking (injected server checker).
- Existing guide/dashboard render tests re-pinned to fixture files.

## Trust model

team.toml is operator config, like tob.toml — not evidence. No gate records
flow through it; a wrong roster is a cosmetic defect, not an integrity one.

## From the change's testing.md

# Testing

## Verification

1. `swift test` green including new TeamRoster tests and re-pinned render tests.

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-core-54 | swift test TeamRosterTests + guide/dashboard/onboard render tests |
| REQ-dashboard-1 | DashboardTests.testModelKeyFromAgentName + fixture-roster render tests; qwen4-reviewer round 3 pass |
| REQ-quest-1 | tob quest sub --help wording check + retired-seat grep over quest help/docs (clean); behavior unchanged |

## Gate

Leif's approval of the change definition, recorded through the lifecycle.

## Where these lessons go

- `specs/core/context.md`
- `specs/dashboard/context.md`
- `specs/quest/context.md`
