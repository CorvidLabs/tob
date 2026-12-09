---
change: move-the-model-team-roster-into-a-config-file-the-tob-config-directory-s-team-toml-shipped-default-glm-5-3-flash-oq4e
artifact: design
---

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
