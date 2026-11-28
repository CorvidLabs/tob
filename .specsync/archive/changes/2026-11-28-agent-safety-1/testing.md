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

## LIVE post-fix re-runs (supervised, 2026-11-28)

1. `tob agent stop flint` → `stopped flint: ["t1cb"]`, live sessions 82 → 81, the
   disposable other session untouched (LIVE 1, B1 proven on the real machine).
2. `tob agent send flint "Reply with the single word ACK."` → exit 0, `t1cp done`,
   transcript contains the text exactly once (LIVE 2, send-once + settle proven).
3. `tob agent party main-five "…"` → exit 0, `1 verdict(s) from 2 advisor(s)`,
   astra's verdict from its reply turn, fable honestly timed out (LIVE 3).
   Also caught live and fixed en route: hc ls reports terminal status as a plain
   string for some terminals (decoder now accepts both), the first send to a
   just-launched session exited 5 "still starting" (send now retries with backoff,
   text still sent once), legacy ledger rows without work_item broke the chain
   walk (chain now hashes lines as written), and the cast ignored the declared-role
   aliases (normalization wired into the role match).

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-core-27 (amended) | SeatsConfigTests: tob.toml parse, role field, seats.toml leftover refused with migration hint; empty-HOME run prints pointer, exit 0; roster renders exactly the configured seats; cast refuses duplicate/unknown roles. |
| REQ-core-36 | Fake-hc: second live session survives `agent <name> stop`; unknown name refuses naming the seats file; unimplemented harness refuses; no-template refuses; spawn-if-needed; text sent once; .unobserved exits non-zero; unknown quest prints why. |
| REQ-core-37 | Fake-hc driving HerdrHarness: launch-handle path honours timeout; shared round deadline bounds the round; poll verdicts from reply turns; one advisor's error preserves collected answers; blocked/no-turn is not a verdict; non-zero exit on failed round. |
| REQ-core-38 | Ledger: work-item dedup; verify catches last-row edit, truncation, forged append, replaced file; hash-as-written; torn final line reported + repaired without silent rewrite; award sizes in binary (no --profile read); ledger add removed; binding digest compared before spawn (template included) with both bindings named; casting-never-reads-character-state test. |
