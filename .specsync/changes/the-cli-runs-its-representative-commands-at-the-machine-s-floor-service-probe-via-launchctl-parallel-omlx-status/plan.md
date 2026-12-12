---
change: the-cli-runs-its-representative-commands-at-the-machine-s-floor-service-probe-via-launchctl-parallel-omlx-status
artifact: plan
---

# Plan

## Approach

Retrospective settlement: the work is committed (f7efb459..15f6a5ef, 8 commits) and
verified (full suite 788/0, checks.sh 118/0, benchmark record 47.8ms). This change
captures the committed state in the SpecSync contract (delta REQ-core-cli-latency-1),
binds it to criterion TOB-23, and runs the lifecycle gates so the arc counts as final
product (Leif: "Bring through Chough", 2026-12-12).

## Out of scope

- Any further optimization. Leif ruled "Neither — close it": the dep-pin rule stays
  (the ~3.76ms/cmd dyld-framework tax is out of scope) and the omlx keychain ACL is
  unchanged (the ~10ms `security` subprocess wall stays). Both levers are deferred.
- oMLX server config; Package.swift dependency URLs/versions; harness special-casing.

## Steps

1. Capture criterion TOB-23 under chough session 2026-12-12-cli-latency (done).
2. Create this change; answer the interview; write the delta with `####` sub-headings
   (the materialize/compare lesson from the q-18-1 loop).
3. Map the arc's files into `specs/core/core.spec.md` (RawHTTP.swift, TobKit/Omlx.swift,
   RawHTTPTests.swift) — done alongside the delta.
4. Approve the definition (Leif's relayed authorization, citations in approvals.json).
5. Verify: checks.sh (targeted gates), full suite, one benchmark run on HEAD as AC5
   evidence (quiet window; the co-tenant burst source finished, so windows are quiet).
6. `specsync change check --commit`; scoped review; ship/archive on the arc's PR.

## Risks

- Benchmark windows: a burst can push AC5 above 55ms without any code change — the
  quiet-window rule and min-based statistic handle this; a burst run is discarded,
  not evidence.
- Merge with main: main advanced past f7efb459 (#148 board renderer); hi/tob.md will
  gain TOB-22 (from main) and TOB-23 (here) at the same list position — expect a
  small merge conflict to resolve by keeping both lines.

## Constraints consulted

- `.auto/prompt.md` constraints (behavior identical, no overfitting, secrets never
  printed, main checkout untouched).
- Repo AGENTS.md Chough-first rule; chough-workflow skill stage contract.