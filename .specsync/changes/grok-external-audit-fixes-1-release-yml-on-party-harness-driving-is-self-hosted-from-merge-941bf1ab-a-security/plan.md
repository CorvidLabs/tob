---
change: grok-external-audit-fixes-1-release-yml-on-party-harness-driving-is-self-hosted-from-merge-941bf1ab-a-security
artifact: plan
---

# Plan

## Approach

1. release.yml back to macos-15 + comment fix (this branch).
2. Hosted-runner guard job in ci.yml: fails if release.yml is not macos-15;
   fails if the repo is public and any workflow says self-hosted.
3. DaemonRune: close on getpeereid failure; throw on chmod failure;
   second-process persistence test (XCTest spawning a subprocess).
4. Approval binding + verification evidence standards: recorded here as the
   requirement text and honored by the orchestrator flow; the specsync/chough
   tool-layer enforcement is its own follow-up change (those tools are
   external to tob).
5. One-writer rule in tob harness run: probe the git dir (a live agent's
   session store or an exclusive create in .git), refuse with the holder
   named.

## Out of scope

- Changing specsync/chough tool internals (external repo) — the binding rules
  are recorded as requirements here and a follow-up ticket targets the tool.
- Revocation of pi trust decisions (parked).

## Steps

1-2: workflow edits + guard; rg verify.
3: DaemonRune edits + tests.
5: one-writer probe + tests.
Full suite + lint; specsync change check; commit.

## Risks

- The one-writer probe must not dead-lock with itself: the holder record must
  be pid+boot-id scoped and stale entries ignored.
- The guard job must not fail on the private-repo self-hosted CI jobs — it
  only checks release.yml and the public-repo condition.

## Constraints consulted

- Grok external audit (2026-12-07) — all claims independently verified in
  this tree before this change was cut.
- Leif's approval of the five-part fix plan ("I approve go", pi chat
  2026-12-07).
- REQ-ci-1's two-phase policy (unchanged — this adds enforcement only).
