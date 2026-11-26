---
change: party-dps-meter-aggregate-per-seat-and-per-character-token-generation-rate
---

## Testing

- Unit / fake fixtures: the aggregation runs over fake omlx usage objects and
  fake AgentSamples (never a mock server).
- Real path (TOB-9): the omlx decode runs through the real `OmlxStatusReport` ->
  `OmlxUsage` decoding of the `tob omlx status --json` payload.
- Real path (TOB-9): agent sampling reads a real `hc read` status line shape through
  a fake process result where no live terminal is available in CI.
- Full gate: `fledge run fmt`, `fledge run test`, `fledge run lint`, `chough cases
  run`, then `chough change check <id> --no-commit`.