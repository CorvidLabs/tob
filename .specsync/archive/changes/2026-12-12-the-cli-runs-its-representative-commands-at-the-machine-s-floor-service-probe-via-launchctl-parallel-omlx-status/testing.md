---
change: the-cli-runs-its-representative-commands-at-the-machine-s-floor-service-probe-via-launchctl-parallel-omlx-status
artifact: testing
---

# Testing

Evidence at hand (all on HEAD 15f6a5ef):

- Full suite: 788 tests, 0 failures (re-verified at handoff, 2026-12-12; the
  autoresearch log records the same at #18).
- Correctness gate: `.auto/checks.sh` — `checks OK`, 118 targeted tests, 0 failures
  (run by the handoff receiver, 2026-12-12).
- Benchmark: record 47.8ms suite_ms (#20), confirmed by rerun 48.2ms (#21);
  `.auto/log.jsonl`.

Planned for this change's verification step:

- Re-run the full suite on HEAD in this session (`swift test`).
- One fresh benchmark run via `.auto/measure.sh` in a quiet window as AC5 evidence
  (bound ≤ 55ms; the record 47.8ms plus window variance makes this robust).
- Requirement-evidence rows for REQ-core-cli-latency-1 AC1–AC5 bound below.
## Requirement evidence (REQ-core-cli-latency-1)

| AC | Evidence | When |
|---|---|---|
| AC1 (launchctl probe) | Sources/tob/Commands/Omlx.swift serviceState; RawHTTPTests + checks OK; no `brew services list` spawn on macOS path | committed f7efb459..15f6a5ef |
| AC2 (concurrent gathers) | Sources/TobKit/Omlx.swift `async let` gathers; suite green | same |
| AC3 (raw transport) | Sources/TobKit/RawHTTP.swift; RawHTTPTests 11 tests pass (in the 118-test checks run, 0 failures) | 2026-12-12, this session |
| AC4 (byte-identical behavior) | full suite 788 tests, 0 failures (1 skipped), this session on HEAD 15f6a5ef | 2026-12-12 14:30 |
| AC5 (≤55ms sum-of-mins, quiet window) | `.auto/log.jsonl` #20: 47.8ms, confirmed #21: 48.2ms — both met the quiet-window signature (suite ≤48, help_min ≤8.5, omlx_status_min ≤26) | 2026-12-12, recorded runs |

Busy-window re-runs by this session (NOT evidence — documented discard rule:
untouched floor commands moved >10%): 72.9ms (load 19), 66.5ms, 78.7ms (load
13-19); omlx_status_min swung 34-53ms. The machine was under co-tenant load
throughout; no quiet window occurred before the check. The record anchor runs
(#20/#21) remain the AC5 evidence of record.
