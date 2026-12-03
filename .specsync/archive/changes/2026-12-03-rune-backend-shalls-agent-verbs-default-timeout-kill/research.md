---
change: rune-backend-shalls-agent-verbs-default-timeout-kill
---
# Research

- corvid-agent's PR #74 review (c0aa19a): the six unwritten SHALLs, exact
  file/line anchors (Tob.swift:2421/:2491/:2541, AgentCommandHarness.swift:30,
  the 120s wait cap, kill on a reaped session).
- The Harness trait (DESIGN-harness-layer.md) and the archived rune design
  (DESIGN-rune-swift-port.md): the backend shape the verbs must reach.
- Leif's decision 'Implement fully' over narrowing.
- Prior behavior: makeHarness hard-fails when the Herdr socket is absent —
  the fallback must preserve an honest refusal when neither backend works.
