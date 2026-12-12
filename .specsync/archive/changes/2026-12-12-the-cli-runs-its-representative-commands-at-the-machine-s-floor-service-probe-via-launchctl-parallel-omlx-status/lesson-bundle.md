# Lesson bundle: the-cli-runs-its-representative-commands-at-the-machine-s-floor-service-probe-via-launchctl-parallel-omlx-status

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: The CLI runs its representative commands at the machine's floor: service probe via launchctl, parallel omlx status gathers, raw POSIX HTTP transport for plain http, lazy memoized keychain, with behavior byte-identical
- **Kind**: Feature
- **Specs**: core
- **Paths**: Sources/TobKit/RawHTTP.swift, Sources/TobKit/Omlx.swift, Sources/tob/Commands/Omlx.swift, Tests/TobKitTests/RawHTTPTests.swift
- **Acceptance**: AC1: omlx status probes the service with launchctl print (gui/UID/sh.brew.omlx, fallback label homebrew.mxcl.omlx; brew services list kept only on non-Darwin) and never spawns brew services list on macOS. AC2: the omlx status gathers (API key, service state, cache info, HTTP calls) run concurrently, not sequentially. AC3: plain-http oMLX calls go through the raw POSIX-socket transport (Sources/TobKit/RawHTTP.swift) with EINTR-safe retries and honest throws; https still uses URLSession; 401 passthrough and header/query propagation preserved. AC4: behavior is byte-identical: same JSON keys and fields, same pretty output, same exit codes, same error messages; the full test suite passes. AC5: in a quiet window on the reference machine, the four-command suite (help, guide models, vault path, omlx status --json) measures at most 55ms sum-of-per-command-mins (RUNS=31)

## Evidence

- Verification commit: `bd6fb2f0ee7b3fed8b955706356812e7b3d2ee7c`
- Base commit: `15f6a5ef2159584f6698e651b4739135eaf7308e`
- Verified by: `specsync check --spec core --spec omlx`

## From the change's context.md

# Context

## What led here

Leif's autoresearch mission (`.auto/prompt.md`) set the objective: reduce end-to-end
wall time of representative CLI invocations on this machine against the local oMLX
server. The session ran as a governed experiment loop (`.auto/measure.sh`,
`.auto/checks.sh`, `.auto/log.jsonl` — 23 logged experiments) and converged at
47.8ms suite_ms (sum of per-command mins, RUNS=31), down from the 861ms first
baseline (−94.4%), with byte-identical behavior and the full suite green.

## What a session picking this up mid-flight needs to know

- The work is already committed, directly, on this branch (f7efb459..15f6a5ef, 8
  commits): parallel gathers, launchctl service probe (−700ms), lazy memoized
  keychain + single-session warm-up, minimal URLSessionConfiguration, raw
  POSIX-socket HTTP GET for plain http + batched cache-dir prefetch, EINTR
  hardening, RawHTTPTests (11) + slimmed checks.sh. This change settles that arc
  through the lifecycle retroactively (Leif: "Bring through Chough", 2026-12-12).
- Dead ends are recorded in `.auto/ideas.md` — do not retry: in-process keychain
  reads (ACL, −128), speculative prefetch (~1ms, below noise), TCP pre-connect
  (~1-2ms, below noise), two URLSession instances, nonisolated gathers (neutral).
- Leif's scoping decisions (2026-12-12, this pi chat): dep-pin rule stays
  (Package.swift exact tags, no path deps — the ~3.76ms/cmd dyld-framework tax is
  out of scope), the omlx keychain ACL is unchanged (the ~10ms `security`
  subprocess wall stays). Both levers are deferred, not authorized.
- Measurement discipline on this shared machine: medians swing ±40% with
  co-tenant load; mins hold ±18%. The metric is sum-of-mins. Never benchmark
  what was not just compiled (measure.sh always rebuilds). Quiet-window rule:
  fire only when suite_ms ≤ 48, help_min ≤ 8.5, omlx_status_min ≤ 26.

## Already ruled out

Nothing further in repo scope: floor decomposition (bare Swift 3.72ms,
+Foundation 5.84ms, +CLI tree 10.40ms) leaves only the two deferred levers and
server-side GET time.

## From the change's design.md

# Design

No new design: the implemented architecture is being captured. Summary of the
committed shape (f7efb459..15f6a5ef):

- `Sources/TobKit/RawHTTP.swift` (new, 303 lines): minimal HTTP/1.1 GET over a
  POSIX socket for plain-http endpoints — content-length and chunked framing,
  split-write/EINTR-safe reads, honest throws (no fatalError), 401 and header/query
  passthrough. ByteBuffer helper. HTTPS unaffected (URLSession).
- `Sources/TobKit/Omlx.swift`: `async let` concurrency across the status gathers;
  lazy memoized API key inside the OmlxClient actor; single URLSession with a
  minimal configuration (no cache/cookies); transport selection — raw socket for
  plain http, URLSession otherwise; batched cache-directory property prefetch
  instead of per-child `fileExists`.
- `Sources/tob/Commands/Omlx.swift`: service probe via `launchctl print
  gui/<uid>/sh.brew.omlx` with `homebrew.mxcl.omlx` fallback; `brew services list`
  retained only on non-Darwin.
- `Tests/TobKitTests/RawHTTPTests.swift` (new, 229 lines): 11 tests over framing,
  failures, and passthrough behavior of the raw transport.

Design constraints honored: byte-identical behavior (same JSON keys/fields, pretty
output, exit codes, error messages); no benchmark special-casing; secrets never
printed; dep-pin rule untouched.

## From the change's testing.md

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

## Where these lessons go

- `specs/core/context.md`
