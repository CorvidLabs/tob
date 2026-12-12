# Testing

- Unit tests: seats reader (missing/empty/malformed config), roster honesty
  (no-evidence sheet at level 0), cast refusal paths, outcome persistence
  across processes (spawn a child that writes, parent reads), council
  verdict collection (two agreeing, two disagreeing), XP award mapping.
- The real commands are tested the way they ship: handler-level, with the
  test env pinned (unset TOB_* in the body, restore in defer).
- swift test full suite green; chough cases check exit 0.

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-core-27 | SeatsConfigTests (roster parse, missing/empty config honest-empty pointer); CharacterTests with TOB_LEDGER isolation (no-evidence sheet at level 0, exact award math); live verification on this machine: real 5-seat config renders exactly those characters, FLINT Lv1 245/400 with ledger+citation provenance, FABLE honest empty sheet; PartyCastTests + AgentPartyCouncilTests (cast refusals, binding digests, council verdict files, disagreement line, shared deadline); HarnessRealPathTests + TobCommandTests (agent send/stop/do through the trait, refusal paths); EvidenceLedgerTests (chain tamper refusal, dedup, no-citation-no-row, CLI round trip); full suite 293/0 on this tree (fledge run test exit 0). |
