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
(/tmp/reviews/public-ci-{astra,fable}.md).

## Flip TODO location

The hosted-runner flip is tracked in the tob quest store (tob quest, q-20) as a
subquest tied to the visibility switch, and by the embedded instructions in each
workflow file. The quest store lives outside the repo (~/.tob/quests), so the
in-repo pointer is this paragraph plus the workflow comments.
