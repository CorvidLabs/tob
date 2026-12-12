---
change: the-cli-runs-its-representative-commands-at-the-machine-s-floor-service-probe-via-launchctl-parallel-omlx-status
artifact: research
---

# Research

Recorded in the session ledger rather than duplicated:

- Floor decomposition (bare Swift 3.72ms → +Foundation 5.84ms → +CLI tree 10.40ms;
  the +4.56ms is ASP parse ~0.8ms + ~3.76ms dyld mapping of dependency-linked
  frameworks) — `.auto/ideas.md`, "Measurement facts".
- Dead ends with measured numbers (in-process keychain ACL −128, prefetch ~1ms,
  TCP pre-connect ~1-2ms, two URLSession instances ~7ms, nonisolated gathers
  neutral-by-A/B) — `.auto/ideas.md`, "Dead ends".
- Measurement methodology (medians ±40% vs mins ±18% under co-tenant load;
  min-of-31 as the uncontended cost; stale-binary harness bug fixed) —
  `.auto/ideas.md`, "Harness integrity"; full per-experiment reasoning in
  `.auto/log.jsonl` (23 entries).
- Deferred levers requiring Leif's authorization: dep-pin rule lift (~11ms of the
  47.8ms suite), omlx keychain ACL (~10ms). Leif ruled 2026-12-12: "Neither —
  close it".