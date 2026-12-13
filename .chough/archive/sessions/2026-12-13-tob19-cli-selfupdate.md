---
kind: session
id: 2026-12-13-tob19-cli-selfupdate
aliases: [tob19-cli-selfupdate]
objective: "q-19: tob CLI self-update + in-binary experience (TOB-19): tob update downloads the release asset, verifies SHA-256, installs into the user's local bin directory with explicit network only and a plain offline failure; passive daily release check with a non-blocking hint; guide/onboard teach the chough-first session rule"
stage: done
stage_status: archived
iteration: 1
native_change: tob-updates-itself-from-github-releases-with-sha-256-verification-checks-passively-once-a-day-with-a-non-blocking-hint
criteria: [TOB-19]
observations:
  - 2026-12-13-q-19-verified-by-the-orchestrator-red-first-pins-build-exit-1
  - 2026-12-13-tc-core-version-single-constant
  - 2026-12-13-tc-core-version-single-constant-4e9d50
  - 2026-12-13-tc-core-version-single-constant-passing-post-materialization
  - 2026-12-13-req-core-cli-update-1-q-19-review-round-1-verification-at
  - 2026-12-13-req-core-cli-update-1-q-19-review-round-1-python3-tools-lint
  - 2026-12-13-req-core-cli-update-1-q-19-review-round-1-real-path-smoke-at
  - 2026-12-13-req-core-cli-update-1-q-19-review-round-2-minors-verification
  - 2026-12-13-req-core-cli-update-1-q-19-review-round-2-real-path-smoke-at
closed: 2026-12-13
outcome: done
---
# q-19: tob CLI self-update + in-binary experience (TOB-19): tob update downloads the release asset, verifies SHA-256, installs into the user's local bin directory with explicit network only and a plain offline failure; passive daily release check with a non-blocking hint; guide/onboard teach the chough-first session rule

## Goal

q-19: tob CLI self-update + in-binary experience (TOB-19): tob update downloads the release asset, verifies SHA-256, installs into the user's local bin directory with explicit network only and a plain offline failure; passive daily release check with a non-blocking hint; guide/onboard teach the chough-first session rule

## Where it stands

- q-19 worker slice on q19-cli-selfupdate @ c4f2c19: red-first 17 pins (SelfUpdateTests, localhost fake release server) + implementation (SelfUpdate.swift, tob update, passive daily hint on --version/status, guide chough + onboard session-first) + changelog.d + change tasks/testing evidence rows; swift test 833/0/1-skip exit 0, lint exit 0, real-path smoke done
- Review round 1 (BLOCK) fixed red-first at 41d8d24 + records at c2aa1a6: B1 regular-file/symlink/Mach-O checks + tob.prev retention; M1 tag-pinned download channel; M2 strict-newer guard with --force; M4 loopback-only test seam with stderr announcement; M5 evidence entries naming the real suite runs; N1 prerelease compare; N2 bounded tar (120s). 24/24 filter, 840/0/1-skip full suite, lint clean, real-path smoke verified. M3: approval-record affected_paths drift documented for the orchestrator — a worker edit was proven to invalidate the definition approval and was reverted.
- Review round 2 minors closed red-first at 71e8d96 + records at 9463fad: arm64 arch guard (fat skipped, thin must carry CPU_TYPE_ARM64), staging copy/mode failures mapped to .install (every-failure-speaks), bad TOB_UPDATE_API_BASE surfaces a one-line stderr hint note instead of silence. 29/29 filter, 845/0/1-skip full suite, lint clean, real-path note verified. N3/N5/N6/N9 and M3 left to the orchestrator per dispatch.

## Decisions and why

- 0xLeif decided "q-19 scope approval: REQ-core-cli-update-1 (self-update SHA-256, explicit network, daily-stamp hint, in-binary chough-first guide/onboard; affected_paths core; new files SelfUpdate.swift + Update.swift + SelfUpdateTests.swift)": "both" (pi chat session 01a26abf-ffc9-7183-8cd3-baf23b3f5b45, 2026-12-13 ~10:15 local — Leif's reply 'both' to the two scope-approval screens for q-19 (REQ-core-cli-update-1) and q-20 (REQ-core-morning-lessons-1); relayed by the GLM orchestrator seat); recorded by pi agent (GLM-5.3-Flash orchestrator seat, session 2026-12-13-tob19-cli-selfupdate); a relayed claim, not authenticated; ran specsync change approve tob-updates-itself-from-github-releases-with-sha-256-verification-checks-passively-once-a-day-with-a-non-blocking-hint as 0xLeif
- 0xLeif decided "Leif's scope approval of the DRAFT SpecSync change tob-updates-itself-…-non-blocking-hint (REQ-core-cli-update-1) — the orchestrator records the gate; the worker does not approve": "both" (pi chat session 01a26abf-ffc9-7183-8cd3-baf23b3f5b45, 2026-12-13 ~10:15 local — Leif's reply 'both' to the two scope-approval screens for q-19 (REQ-core-cli-update-1) and q-20 (REQ-core-morning-lessons-1); relayed by the GLM orchestrator seat); recorded by pi agent (GLM-5.3-Flash orchestrator seat, session 2026-12-13-tob19-cli-selfupdate); a relayed claim, not authenticated
- 0xLeif decided "Leif's scope approval of the change definition (unchanged gate — not touched, not recorded by this worker)": "both approve" (pi chat session 01a26abf-ffc9-7183-8cd3-baf23b3f5b45, 2026-12-13 ~11:30 local, message immediately following the orchestrator's two accept-gate screens (q-19 scope correction + accept, q-20 accept): Leif's typed reply 'both approve' approving both the corrected scope record (SelfUpdate.swift, Update.swift, Onboard.swift, SelfUpdateTests.swift, Tob.swift; install.sh untouched — record fix, not diff change) and the implementation-accept ship; relayed by the GLM orchestrator seat, confirmed by Leif directly in the same chat); recorded by pi agent (GLM-5.3-Flash orchestrator seat, session 2026-12-13-tob19-cli-selfupdate); a relayed claim, not authenticated; ran specsync change review tob-updates-itself-from-github-releases-with-sha-256-verification-checks-passively-once-a-day-with-a-non-blocking-hint as 0xLeif with verdict pass

## What was verified

- 1 earlier run of the cases below is kept in this story's receipts, not listed here.
- q-19 verified by the orchestrator: red-first pins (build exit 1 pre-implementation) -> 17/17 SelfUpdateTests; full suite 833/0/1 skip exit 0; lint clean (Tob.swift 783<800); real-path tob --version wrote stamp; offline tob update exit 1 naming the host; guide chough carries the session-first rule ^2026-12-13-q-19-verified-by-the-orchestrator-red-first-pins-build-exit-1
- Ran swift test --filter testCLIVersionLiteralAndTobKitVersionMatchThePinnedRelease for TC-core-version-single-constant: passed (exit 0). - c325044e59b2; limits: outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected; inherited environment variables were not recorded ^2026-12-13-tc-core-version-single-constant-4e9d50
- TC-core-version-single-constant passing post-materialization (case argv was stale at the 0.3.1 filter name; corrected to the pinned 0.6.0 test) — orchestrator run ^2026-12-13-tc-core-version-single-constant-passing-post-materialization
- REQ-core-cli-update-1 (q-19 review round 1) verification at 41d8d24: full swift test — 840 executed, 0 failures, 1 skipped (pre-existing Darwin-only RawHTTP fixture skip), exit 0; swift test --filter SelfUpdateTests — 24 executed, 0 failures, exit 0. Red-first for the round: 11 pins added/adjusted first and seen failing at runtime against the pre-fix behavior (B1 directory/symlink/non-Mach-O/.prev, M1 tag-pinned routes x3, M2 downgrade/force x2, M4 seam refusal, N1 prerelease compare), then implemented; all 24 green after. ^2026-12-13-req-core-cli-update-1-q-19-review-round-1-verification-at
- REQ-core-cli-update-1 (q-19 review round 1): python3 tools/lint_limits.py exit 0 — every file under 800 lines, every function at complexity 15 or under. ^2026-12-13-req-core-cli-update-1-q-19-review-round-1-python3-tools-lint
- REQ-core-cli-update-1 (q-19 review round 1) real-path smoke at 41d8d24: 'tob update' with latest==running refuses — 'no update: tob 0.6.0 is at or ahead of the latest release (0.6.0) — an update must be strictly newer (re-run with --force…)', exit 1, nothing installed; TOB_UPDATE_API_BASE=https://evil.example refused — 'configuration refused: … loopback http(s) URLs only …', exit 1; offline loopback seam announces 'TOB_UPDATE_API_BASE test override active' then 'network failure: cannot reach 127.0.0.1', exit 1, no fake-bin dirs created; 'tob --version' → 0.6.0, exit 0, silent (fresh stamp, no network call). ^2026-12-13-req-core-cli-update-1-q-19-review-round-1-real-path-smoke-at
- REQ-core-cli-update-1 (q-19 review round 2 minors) verification at 71e8d96: swift test --filter SelfUpdateTests — 29 executed, 0 failures, exit 0; full swift test — 845 executed, 0 failures, 1 skipped (pre-existing Darwin-only RawHTTP fixture skip), exit 0; lint_limits exit 0. Red-first: 3 pins failed at runtime pre-fix (wrong-arch x86_64 installed; raw NSCocoaErrorDomain 513 from the unwrapped staging copy; bad-seam passive hint silent), then implemented: arm64 arch guard (fat skipped), mapped staging copy/mode failures, one-line bad-seam hint note. ^2026-12-13-req-core-cli-update-1-q-19-review-round-2-minors-verification
- REQ-core-cli-update-1 (q-19 review round 2) real-path smoke at 71e8d96: TOB_UPDATE_API_BASE=https://evil.example tob --version -> 'tob: update hint disabled — configuration refused: ... loopback http(s) URLs only ... — got https://evil.example' on stderr, 0.6.0 on stdout, exit 0 (hint non-blocking, stdout parseable); valid loopback seam offline -> silent (no note), exit 0. ^2026-12-13-req-core-cli-update-1-q-19-review-round-2-real-path-smoke-at

## Bugs

None.

## Open threads

## Timeline

- 2026-12-13T15:50:11Z · start · intent → intent · q-19: tob CLI self-update + in-binary experience (TOB-19): tob update downloads the release asset, verifies SHA-256, installs into the user's local bin directory with explicit network only and a plain offline failure; passive daily release check with a non-blocking hint; guide/onboard teach the chough-first session rule ^t-529b33
  - revision: a74ca448fdf7f93ad04d7a53fe759140ec347ffb
  - by: unknown agent (hc t1t7)
- 2026-12-13T16:37:06Z · gate-opened · intent → intent · Leif's scope approval of the DRAFT SpecSync change tob-updates-itself-…-non-blocking-hint (REQ-core-cli-update-1) — the orchestrator records the gate; the worker does not approve ^t-78dbc5
  - native_change: tob-updates-itself-from-github-releases-with-sha-256-verification-checks-passively-once-a-day-with-a-non-blocking-hint
  - revision: c4f2c195af7f272489dd44f895dbe2926031fc7a
  - holds: intent
  - drives: none
  - by: unknown agent (hc t1w2)
- 2026-12-13T16:44:47Z · gate-opened · intent → intent · q-19 scope approval: REQ-core-cli-update-1 (self-update SHA-256, explicit network, daily-stamp hint, in-binary chough-first guide/onboard; affected_paths core; new files SelfUpdate.swift + Update.swift + SelfUpdateTests.swift) ^t-6e7c1d
  - native_change: tob-updates-itself-from-github-releases-with-sha-256-verification-checks-passively-once-a-day-with-a-non-blocking-hint
  - revision: c4f2c195af7f272489dd44f895dbe2926031fc7a
  - holds: intent
  - drives: approve
  - by: unknown agent (hc t1t7)
- 2026-12-13T17:11:34Z · gate-closed · intent → intent · q-19 scope approval: REQ-core-cli-update-1 (self-update SHA-256, explicit network, daily-stamp hint, in-binary chough-first guide/onboard; affected_paths core; new files SelfUpdate.swift + Update.swift + SelfUpdateTests.swift) ^t-9a1a72
  - native_change: tob-updates-itself-from-github-releases-with-sha-256-verification-checks-passively-once-a-day-with-a-non-blocking-hint
  - revision: 884d8f66890e647a92e4339ae36258add91447d2
  - relayed_by:
    - decided_by: leif
    - words: both
    - where: pi chat session 01a26abf-ffc9-7183-8cd3-baf23b3f5b45, 2026-12-13 ~10:15 local — Leif's reply 'both' to the two scope-approval screens for q-19 (REQ-core-cli-update-1) and q-20 (REQ-core-morning-lessons-1); relayed by the GLM orchestrator seat
    - recorded_by: pi agent (GLM-5.3-Flash orchestrator seat, session 2026-12-13-tob19-cli-selfupdate)
    - summary_digest: c9298a39221ad8335197fed8e73bee3267a4ae8c5ba10d46c58cdb2fe7c979fc
    - list: e9463d8be1d0
    - native: specsync change approve tob-updates-itself-from-github-releases-with-sha-256-verification-checks-passively-once-a-day-with-a-non-blocking-hint
    - actor: 0xLeif
  - by: unknown agent (hc t1t7)
- 2026-12-13T17:11:37Z · gate-closed · intent → intent · Leif's scope approval of the DRAFT SpecSync change tob-updates-itself-…-non-blocking-hint (REQ-core-cli-update-1) — the orchestrator records the gate; the worker does not approve ^t-9c4b0f
  - native_change: tob-updates-itself-from-github-releases-with-sha-256-verification-checks-passively-once-a-day-with-a-non-blocking-hint
  - revision: 884d8f66890e647a92e4339ae36258add91447d2
  - relayed_by:
    - decided_by: leif
    - words: both
    - where: pi chat session 01a26abf-ffc9-7183-8cd3-baf23b3f5b45, 2026-12-13 ~10:15 local — Leif's reply 'both' to the two scope-approval screens for q-19 (REQ-core-cli-update-1) and q-20 (REQ-core-morning-lessons-1); relayed by the GLM orchestrator seat
    - recorded_by: pi agent (GLM-5.3-Flash orchestrator seat, session 2026-12-13-tob19-cli-selfupdate)
    - summary_digest: a0d2955910c6353fc44e288cbe7721d65c7e144c37763b72dfcefb17aaae956d
    - list: e9463d8be1d0
  - by: unknown agent (hc t1t7)
- 2026-12-13T17:12:25Z · direct-native-write · intent → intent · tob-updates-itself-from-github-releases-with-sha-256-verification-checks-passively-once-a-day-with-a-non-blocking-hint's lifecycle records changed outside Chough: state.json changed, verification.json added, verification-attempts.json added; state approved → verifying ^t-79499d
  - native_change: tob-updates-itself-from-github-releases-with-sha-256-verification-checks-passively-once-a-day-with-a-non-blocking-hint
  - revision: 20a152b76af056f41c62d305030950fae3fd85af
  - direct_write:
    - change: tob-updates-itself-from-github-releases-with-sha-256-verification-checks-passively-once-a-day-with-a-non-blocking-hint
    - files:
      - state.json: changed
      - verification.json: added
      - verification-attempts.json: added
    - before_state: approved
    - after_state: verifying
  - by: unknown agent (hc t1t7)
- 2026-12-13T17:12:25Z · advance · intent → design ·  ^t-89c381
  - native_change: tob-updates-itself-from-github-releases-with-sha-256-verification-checks-passively-once-a-day-with-a-non-blocking-hint
  - revision: 20a152b76af056f41c62d305030950fae3fd85af
  - by: unknown agent (hc t1t7)
- 2026-12-13T17:12:46Z · advance · design → plan ·  ^t-f3c67c
  - native_change: tob-updates-itself-from-github-releases-with-sha-256-verification-checks-passively-once-a-day-with-a-non-blocking-hint
  - revision: 20a152b76af056f41c62d305030950fae3fd85af
  - by: unknown agent (hc t1t7)
- 2026-12-13T17:12:58Z · advance · plan → build · native:verifying ^t-2a7209
  - native_change: tob-updates-itself-from-github-releases-with-sha-256-verification-checks-passively-once-a-day-with-a-non-blocking-hint
  - gate: native:verifying
  - revision: 20a152b76af056f41c62d305030950fae3fd85af
  - by: unknown agent (hc t1t7)
- 2026-12-13T17:13:05Z · advance · build → test · native:verifying ^t-7f1f90
  - native_change: tob-updates-itself-from-github-releases-with-sha-256-verification-checks-passively-once-a-day-with-a-non-blocking-hint
  - gate: native:verifying
  - revision: 20a152b76af056f41c62d305030950fae3fd85af
  - by: unknown agent (hc t1t7)
- 2026-12-13T17:14:55Z · advance · test → accept · native:verifying ^t-b64ca3
  - native_change: tob-updates-itself-from-github-releases-with-sha-256-verification-checks-passively-once-a-day-with-a-non-blocking-hint
  - gate: native:verifying
  - revision: 20a152b76af056f41c62d305030950fae3fd85af
  - by: unknown agent (hc t1t7)
- 2026-12-13T17:49:33Z · correction · accept → accept · Citation precision correction (Leif confirmed 2026-12-13 in this pi chat: 'yes both'): the recorded words 'both' were Leif's typed reply in pi chat session 01a26abf-ffc9-7183-8cd3-baf23b3f5b45, the message immediately following the orchestrator's two scope-approval screens for q-19 (REQ-core-cli-update-1) and q-20 (REQ-core-morning-lessons-1), ~10:15 local 2026-12-13. Leif re-confirmed verbatim 'yes both' when asked whether 'both' was his yes to both definition gates. Decision, actor and digest stand; the where-line now carries the message-level citation. Confirmed directly to the recording agent (GLM orchestrator seat). ^t-f6427d
  - corrects: ^t-9a1a72
  - by: unknown agent (hc t1t7)
- 2026-12-13T17:49:34Z · correction · accept → accept · Citation precision correction (Leif confirmed 2026-12-13 in this pi chat: 'yes both'): same reply as the sibling gate — Leif's typed 'both' in pi chat session 01a26abf-ffc9-7183-8cd3-baf23b3f5b45 answered BOTH scope-approval screens (q-19 and q-20) in one message, ~10:15 local 2026-12-13; re-confirmed verbatim 'yes both'. Decision, actor and digest stand; where-line carries the message-level citation. Confirmed directly to the recording agent (GLM orchestrator seat). ^t-30e70f
  - corrects: ^t-9c4b0f
  - by: unknown agent (hc t1t7)
- 2026-12-13T18:12:17Z · gate-opened · accept → accept · Leif's scope approval of the change definition (unchanged gate — not touched, not recorded by this worker) ^t-d79ecd
  - native_change: tob-updates-itself-from-github-releases-with-sha-256-verification-checks-passively-once-a-day-with-a-non-blocking-hint
  - revision: c2aa1a68719b6913c82ad72ce6d1cedf7b001a2a
  - holds: accept
  - drives: review
  - by: unknown agent (hc t1w2)
- 2026-12-13T19:08:06Z · gate-closed · accept → accept · Leif's scope approval of the change definition (unchanged gate — not touched, not recorded by this worker) ^t-0c06f2
  - native_change: tob-updates-itself-from-github-releases-with-sha-256-verification-checks-passively-once-a-day-with-a-non-blocking-hint
  - revision: 0bd03a515716081e3a9e65e1791c3f42d3ed1987
  - relayed_by:
    - decided_by: leif
    - words: both approve
    - where: pi chat session 01a26abf-ffc9-7183-8cd3-baf23b3f5b45, 2026-12-13 ~11:30 local, message immediately following the orchestrator's two accept-gate screens (q-19 scope correction + accept, q-20 accept): Leif's typed reply 'both approve' approving both the corrected scope record (SelfUpdate.swift, Update.swift, Onboard.swift, SelfUpdateTests.swift, Tob.swift; install.sh untouched — record fix, not diff change) and the implementation-accept ship; relayed by the GLM orchestrator seat, confirmed by Leif directly in the same chat
    - recorded_by: pi agent (GLM-5.3-Flash orchestrator seat, session 2026-12-13-tob19-cli-selfupdate)
    - summary_digest: 30d1ad686009b21cb833b66989156d712080abff3dda0267a423bfb895f28f1f
    - list: 0fde91488a17
    - native: specsync change review tob-updates-itself-from-github-releases-with-sha-256-verification-checks-passively-once-a-day-with-a-non-blocking-hint
    - actor: 0xLeif
  - by: unknown agent (hc t1t7)
- 2026-12-13T19:08:07Z · advance · accept → done · native:archived ^t-eb6984
  - native_change: tob-updates-itself-from-github-releases-with-sha-256-verification-checks-passively-once-a-day-with-a-non-blocking-hint
  - gate: native:archived
  - revision: 0bd03a515716081e3a9e65e1791c3f42d3ed1987
  - by: unknown agent (hc t1t7)

Closed 2026-12-13: done.

## Receipts

```yaml
receipts:
  - id: 2026-12-13-q-19-verified-by-the-orchestrator-red-first-pins-build-exit-1
    claim: "q-19 verified by the orchestrator: red-first pins (build exit 1 pre-implementation) -> 17/17 SelfUpdateTests; full suite 833/0/1 skip exit 0; lint clean (Tob.swift 783<800); real-path tob --version wrote stamp; offline tob update exit 1 naming the host; guide chough carries the session-first rule"
    result: passed
    revision: c4f2c195af7f272489dd44f895dbe2926031fc7a
    environment: macOS arm64, swift 6, full suite
    content: cf64e3becf912d2a0269326440471734de4c63ad80e0869a688a51dd25c4bbf0
    criteria: TOB-19
    observed: 2026-12-13T16:45:20Z
    actor: unknown agent (hc t1t7)
  - id: 2026-12-13-tc-core-version-single-constant
    claim: "Ran swift test --filter testCLIVersionLiteralAndTobKitVersionAreBothThreePointOneAndMatch for TC-core-version-single-constant: failed (exit 0)."
    result: failed
    command: swift test --filter testCLIVersionLiteralAndTobKitVersionAreBothThreePointOneAndMatch
    revision: 20a152b76af056f41c62d305030950fae3fd85af
    environment: macOS arm64, swift 6, main suite
    content: 9eb46957a10064b11dbadcf93681d2b012bcccd1f566de486e1f6bacff513dd8
    fingerprint: sha256:006942cb8f7f8d6bbea948b9e2b9253320a8f95697ceaf2a6b114a07a3905d3c
    case: TC-core-version-single-constant
    case_digest: f3a2a5c43d20b9c5f7592fe2b5d6cc0e78ca6379b0946c68b4fb7d5ed0cdb2b5
    criteria: TOB-1, TOB-7
    requirements: REQ-core-1
    limitations: "expected output missing: \"Executed 1 test, with 0 failures\"; outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected; inherited environment variables were not recorded"
    observed: 2026-12-13T17:13:34Z
    duration_seconds: 5
    actor: unknown agent (hc t1t7)
  - id: 2026-12-13-tc-core-version-single-constant-4e9d50
    claim: "Ran swift test --filter testCLIVersionLiteralAndTobKitVersionMatchThePinnedRelease for TC-core-version-single-constant: passed (exit 0)."
    result: passed
    command: swift test --filter testCLIVersionLiteralAndTobKitVersionMatchThePinnedRelease
    revision: 20a152b76af056f41c62d305030950fae3fd85af
    environment: macOS arm64, swift 6, main suite
    content: 9eb46957a10064b11dbadcf93681d2b012bcccd1f566de486e1f6bacff513dd8
    fingerprint: sha256:c325044e59b2ee35c80670d8a74193666a6c725e8c97655d484f6e72a30feb58
    case: TC-core-version-single-constant
    case_digest: 7bf71fdb303ed4acea967ccf4e511f7a72ff084fbca0bda230dd33f0bb67f868
    criteria: TOB-1, TOB-7
    requirements: REQ-core-1
    limitations: outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected; inherited environment variables were not recorded
    observed: 2026-12-13T17:14:36Z
    duration_seconds: 3
    actor: unknown agent (hc t1t7)
  - id: 2026-12-13-tc-core-version-single-constant-passing-post-materialization
    claim: TC-core-version-single-constant passing post-materialization (case argv was stale at the 0.3.1 filter name; corrected to the pinned 0.6.0 test) — orchestrator run
    result: passed
    revision: 20a152b76af056f41c62d305030950fae3fd85af
    environment: macOS arm64, swift 6, main suite
    content: 9eb46957a10064b11dbadcf93681d2b012bcccd1f566de486e1f6bacff513dd8
    criteria: TOB-19
    observed: 2026-12-13T17:14:49Z
    actor: unknown agent (hc t1t7)
  - id: 2026-12-13-req-core-cli-update-1-q-19-review-round-1-verification-at
    claim: "REQ-core-cli-update-1 (q-19 review round 1) verification at 41d8d24: full swift test — 840 executed, 0 failures, 1 skipped (pre-existing Darwin-only RawHTTP fixture skip), exit 0; swift test --filter SelfUpdateTests — 24 executed, 0 failures, exit 0. Red-first for the round: 11 pins added/adjusted first and seen failing at runtime against the pre-fix behavior (B1 directory/symlink/non-Mach-O/.prev, M1 tag-pinned routes x3, M2 downgrade/force x2, M4 seam refusal, N1 prerelease compare), then implemented; all 24 green after."
    result: passed
    revision: 41d8d240e36310b375c4649cd696ed5c1dec3a40
    environment: macOS arm64 (this Mac), swift 6 toolchain, code commit 41d8d24 on q19-cli-selfupdate
    content: 7ce48e89254cba1cd74d103234c5c28094fd640e4daf3c3d862e855881bdc20a
    criteria: TOB-19
    observed: 2026-12-13T18:10:36Z
    actor: unknown agent (hc t1w2)
  - id: 2026-12-13-req-core-cli-update-1-q-19-review-round-1-python3-tools-lint
    claim: "REQ-core-cli-update-1 (q-19 review round 1): python3 tools/lint_limits.py exit 0 — every file under 800 lines, every function at complexity 15 or under."
    result: passed
    revision: 41d8d240e36310b375c4649cd696ed5c1dec3a40
    environment: macOS arm64, code commit 41d8d24
    content: 7ce48e89254cba1cd74d103234c5c28094fd640e4daf3c3d862e855881bdc20a
    criteria: TOB-19
    observed: 2026-12-13T18:10:47Z
    actor: unknown agent (hc t1w2)
  - id: 2026-12-13-req-core-cli-update-1-q-19-review-round-1-real-path-smoke-at
    claim: "REQ-core-cli-update-1 (q-19 review round 1) real-path smoke at 41d8d24: 'tob update' with latest==running refuses — 'no update: tob 0.6.0 is at or ahead of the latest release (0.6.0) — an update must be strictly newer (re-run with --force…)', exit 1, nothing installed; TOB_UPDATE_API_BASE=https://evil.example refused — 'configuration refused: … loopback http(s) URLs only …', exit 1; offline loopback seam announces 'TOB_UPDATE_API_BASE test override active' then 'network failure: cannot reach 127.0.0.1', exit 1, no fake-bin dirs created; 'tob --version' → 0.6.0, exit 0, silent (fresh stamp, no network call)."
    result: passed
    revision: 41d8d240e36310b375c4649cd696ed5c1dec3a40
    environment: macOS arm64, debug binary .build/debug/tob at 41d8d24, real GitHub API
    content: 7ce48e89254cba1cd74d103234c5c28094fd640e4daf3c3d862e855881bdc20a
    criteria: TOB-19
    observed: 2026-12-13T18:10:48Z
    actor: unknown agent (hc t1w2)
  - id: 2026-12-13-req-core-cli-update-1-q-19-review-round-2-minors-verification
    claim: "REQ-core-cli-update-1 (q-19 review round 2 minors) verification at 71e8d96: swift test --filter SelfUpdateTests — 29 executed, 0 failures, exit 0; full swift test — 845 executed, 0 failures, 1 skipped (pre-existing Darwin-only RawHTTP fixture skip), exit 0; lint_limits exit 0. Red-first: 3 pins failed at runtime pre-fix (wrong-arch x86_64 installed; raw NSCocoaErrorDomain 513 from the unwrapped staging copy; bad-seam passive hint silent), then implemented: arm64 arch guard (fat skipped), mapped staging copy/mode failures, one-line bad-seam hint note."
    result: passed
    revision: 71e8d96bd325b274f0e001f019a1e901025d4136
    environment: macOS arm64 (this Mac), swift 6 toolchain, code commit 71e8d96 on q19-cli-selfupdate
    content: 98f5a0f785c146a316a7a927296f1ea0e635352cb3ba4e58fab4e6c82893fa73
    criteria: TOB-19
    observed: 2026-12-13T18:48:33Z
    actor: unknown agent (hc t1w2)
  - id: 2026-12-13-req-core-cli-update-1-q-19-review-round-2-real-path-smoke-at
    claim: "REQ-core-cli-update-1 (q-19 review round 2) real-path smoke at 71e8d96: TOB_UPDATE_API_BASE=https://evil.example tob --version -> 'tob: update hint disabled — configuration refused: ... loopback http(s) URLs only ... — got https://evil.example' on stderr, 0.6.0 on stdout, exit 0 (hint non-blocking, stdout parseable); valid loopback seam offline -> silent (no note), exit 0."
    result: passed
    revision: 71e8d96bd325b274f0e001f019a1e901025d4136
    environment: macOS arm64, debug binary .build/debug/tob at 71e8d96
    content: 98f5a0f785c146a316a7a927296f1ea0e635352cb3ba4e58fab4e6c82893fa73
    criteria: TOB-19
    observed: 2026-12-13T18:48:33Z
    actor: unknown agent (hc t1w2)
```
