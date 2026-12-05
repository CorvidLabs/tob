---
change: extract-the-rune-session-engine-into-a-local-swiftpm-package-packages-runecore
artifact: research
---

# Research

- Dependency audit: the eight files import only Foundation/Darwin; no TobKit
  type is referenced (RuneHarness's AgentCommandHarness/SeatsSeat use confirmed
  the adapter must stay).
- Consumers (Harness.swift, Agent.swift, AgentCommandHarness) touch only
  RuneHarness, never the session engine directly.
- SwiftPM path dependencies need no network and no new repo; CI unchanged.
