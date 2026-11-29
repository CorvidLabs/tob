---
id: 2026-11-27-public-readiness-ci-sequencing
title: "CI sequencing: hosted-runner flip rides with the visibility switch (Actions budget blocks hosted macOS on a private repo)"
type: journal
---

## What happened

public-readiness-1's first CI implementation put every pull_request job on hosted
macos-15 immediately (advisor-advised shape). The real CI run on tob#51 failed:
"The job was not started because an Actions budget is preventing further use" —
GitHub-hosted macOS minutes are free only for public repos; on a private repo
they hit the billing budget immediately.

## The revision (verified by the failing run, then re-verified by YAML parse)

- While the repo is private, pull_request jobs stay on the self-hosted runner
  (no stranger can open a PR on a private repo — the hole doesn't exist yet).
- Each workflow now carries flip-at-switch instructions in a comment block.
- REQ-ci-1's contract is two-phase: pre-switch (private: self-hosted allowed,
  checksums + pins + no-pull_request_target enforced NOW) and post-switch
  (public: hosted for every pull_request job and the release job, in the same
  change as the visibility switch).
- Release checksum publication + installer verification stay in this change, so
  the release path is stranger-verifiable from the first public release.

Source: tob#51 CI run 46018167142 annotations; Astra+Fable advisor reports
(<redacted:system-path>,fable}.md).

## Flip TODO location

The hosted-runner flip is tracked in the tob quest store (tob quest, q-20) as a
subquest tied to the visibility switch, and by the embedded instructions in each
workflow file. The quest store lives outside the repo (<redacted:home-path>), so the
in-repo pointer is this paragraph plus the workflow comments.

## Round-3 review note (Leif relayed corvid-agent's verdict, 2026-11-27)

The resolver test's "restore original values" pattern was itself the bug: an
exported TOB_CHOUGH/TOB_HC on a stranger's machine was written back before the
asserts ran. The pin now unsets both for the test body and restores after. Also:
depth now comes from the enumerator's own level (symlinked folders counted by
traversal, not target resolution), the depth cap is pinned from both sides
(exact-4 found, 5 skipped), and specs/core/testing.md's REQ-core-10 row reflects
the new unit tests. Verified on the Mac: 252/0.
