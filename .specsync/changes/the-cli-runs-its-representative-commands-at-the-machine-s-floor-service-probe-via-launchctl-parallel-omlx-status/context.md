---
change: the-cli-runs-its-representative-commands-at-the-machine-s-floor-service-probe-via-launchctl-parallel-omlx-status
artifact: context
---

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