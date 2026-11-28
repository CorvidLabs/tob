---
change: agent-safety-1
artifact: testing
---

# Testing

Strategy: every fix lands with the test that proves it closed. All agent/harness
tests run against a fake `hc` executable driving the REAL HerdrHarness path (no mock
harness). Per the hands-off rule, real-machine commands are frozen; the only live
runs are the supervised ones this brief asks for (done pre-fix: poll, send, empty-HOME;
re-run post-fix to prove honest outcomes and non-zero failure exits).

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-core-27 (amended) | SeatsConfigTests: tob.toml parse, role field, seats.toml leftover refused with migration hint; empty-HOME run prints pointer, exit 0; roster renders exactly the configured seats; cast refuses duplicate/unknown roles. |
| REQ-core-36 | Fake-hc: second live session survives `agent <name> stop`; unknown name refuses naming the seats file; unimplemented harness refuses; no-template refuses; spawn-if-needed; text sent once; .unobserved exits non-zero; unknown quest prints why. |
| REQ-core-37 | Fake-hc driving HerdrHarness: launch-handle path honours timeout; shared round deadline bounds the round; poll verdicts from reply turns; one advisor's error preserves collected answers; blocked/no-turn is not a verdict; non-zero exit on failed round. |
| REQ-core-38 | Ledger: work-item dedup; verify catches last-row edit, truncation, forged append, replaced file; hash-as-written; torn final line reported + repaired without silent rewrite; award sizes in binary (no --profile read); ledger add removed; binding digest compared before spawn (template included) with both bindings named; casting-never-reads-character-state test. |
