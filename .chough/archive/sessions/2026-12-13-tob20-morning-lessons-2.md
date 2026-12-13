---
kind: session
id: 2026-12-13-tob20-morning-lessons-2
aliases: [tob20-morning-lessons-2]
objective: "q-20: morning lessons (TOB-20): the daily morning sweep reads open process-classification bugs and the week's learned journal posts and emits a 'process lessons in force' block in the morning facts; absent inputs mean an absent block; each lesson cites its bug's detection rule (symptom, expected), not the story"
stage: done
stage_status: archived
iteration: 1
native_change: the-morning-sweep-emits-a-process-lessons-in-force-block-in-the-morning-facts-from-open-process-classification-bugs-and
criteria: [TOB-20]
observations:
  - 2026-12-13-q-20-verified-by-the-orchestrator-red-first-5-pins-failed-5-5
  - 2026-12-13-tc-core-version-single-constant
  - 2026-12-13-tc-core-version-single-constant-c12beb
  - 2026-12-13-swift-test-822-tests-1-skipped-0-failures-exit-0-full-suite
  - 2026-12-13-swift-test-822-tests-1-skipped-0-failures-exit-0-full-suite-fd3f3d
closed: 2026-12-13
outcome: done
---
# q-20: morning lessons (TOB-20): the daily morning sweep reads open process-classification bugs and the week's learned journal posts and emits a 'process lessons in force' block in the morning facts; absent inputs mean an absent block; each lesson cites its bug's detection rule (symptom, expected), not the story

## Goal

q-20: morning lessons (TOB-20): the daily morning sweep reads open process-classification bugs and the week's learned journal posts and emits a 'process lessons in force' block in the morning facts; absent inputs mean an absent block; each lesson cites its bug's detection rule (symptom, expected), not the story

## Where it stands

- q-20 worker: red-first 5 morning-lessons pins in Tests/TobKitTests/DaemonTests.swift (5 failures, exit 1 vs nil stub), implementation in Sources/TobKit/MorningLessons.swift + DaemonCore.morningLessonsBlock seam in Sources/TobKit/Daemon.swift, green 5/5; full suite 821 tests 1 skipped 0 failures exit 0; tools/lint_limits.py clean exit 0; evidence rows in the change's tasks.md/testing.md; changelog.d entry; open thread: the morning-facts seat's task text is user config outside the checkout (withdrawn)
- q-20 worker: red-first 5 morning-lessons pins in Tests/TobKitTests/DaemonTests.swift (5 failures, exit 1 vs nil stub), implementation in Sources/TobKit/MorningLessons.swift with the public MorningLessons.block seam (daemon core untouched; change stays core-scoped with the drafted REQ-core-morning-lessons-1 delta; MorningLessons.swift owned by specs/core/core.spec.md), green 5/5; full suite 821 tests 1 skipped 0 failures exit 0; tools/lint_limits.py clean exit 0; chough change ready exit 0; evidence rows in the change's tasks.md/testing.md; changelog.d entry; open thread: the morning-facts seat's task text is user config outside the checkout
- q-20 worker review-fix round (qwen4 review B1/M3): added the `tob morning-lessons` command (Sources/tob/Commands/MorningLessons.swift + registration in Sources/tob/Tob.swift + files: entry in specs/core/core.spec.md) printing MorningLessons.block for the tob workspace, plain text exit 0, nothing-and-exit-0 on absent inputs; new real-binary pin (red: unknown subcommand exit 64; green) + 3 M3 leak-guard pins + 1 false guard (red 3 failures; green); full suite 822 tests 1 skipped 0 failures exit 0; lint clean; cases check exit 0; live smoke over this repo's records -> two-line journal block; M1 limitation noted in the change's context.md (no bug carries classification: process in chough's current vocabulary); M2/M5/M6 accepted as noted in testing.md; suite run recorded via chough evidence add; B2 (approval citation) left untouched for Leif/orchestrator — the session timeline shows the orchestrator's 17:49 correction entry
- q-20 worker review round 2 (glm53 second family PASS): M1 — the tilde rule drops `next.isNumber` ("~822 tests" is prose, not a home path; false pin, red-first); L1 — percentDecoded decodes to a fixpoint bounded at three passes (double-encoded %252F reaches the prefix check; guard pin + direct fixpoint pin, red-first). Red: 6 tests/3 failures exit 1 (2026-12-13T18:42Z); green 6/6; full suite 822/1/0 exit 0; lint exit 0; evidence recorded via chough evidence add. L2/L3 left to the orchestrator (records, not code). Committed locally, not pushed.

## Decisions and why

- 0xLeif decided "q-20 scope approval: REQ-core-morning-lessons-1 (morning-facts block from open process bugs + week's learned posts; rule-not-story; leak-safe; absent-when-absent; MorningLessons.swift collector, daemon untouched)": "both" (pi chat session 01a26abf-ffc9-7183-8cd3-baf23b3f5b45, 2026-12-13 ~10:15 local — Leif's reply 'both' to the two scope-approval screens for q-19 (REQ-core-cli-update-1) and q-20 (REQ-core-morning-lessons-1); relayed by the GLM orchestrator seat); recorded by pi agent (GLM-5.3-Flash orchestrator seat, session 2026-12-13-tob20-morning-lessons-2); a relayed claim, not authenticated; ran specsync change approve the-morning-sweep-emits-a-process-lessons-in-force-block-in-the-morning-facts-from-open-process-classification-bugs-and as 0xLeif
- 0xLeif decided "Implementation review of tob-updates-itself-from-github-releases-with-sha-256-verification-checks-passively-once-a-day-with-a-non-blocking-hint": "both approve" (pi chat session 01a26abf-ffc9-7183-8cd3-baf23b3f5b45, 2026-12-13 ~11:30 local — Leif's typed reply 'both approve' to the orchestrator's two accept-gate screens; this q-19 review gate landed on this checkout's active session by mistake (the q-19 session's own copy already closed it through its ship); Leif's words cover it — pass; relayed by the GLM orchestrator seat); recorded by pi agent (GLM-5.3-Flash orchestrator seat); a relayed claim, not authenticated; ran specsync change review the-morning-sweep-emits-a-process-lessons-in-force-block-in-the-morning-facts-from-open-process-classification-bugs-and as 0xLeif with verdict pass
- 0xLeif decided "Implementation review of the-morning-sweep-emits-a-process-lessons-in-force-block-in-the-morning-facts-from-open-process-classification-bugs-and": "both approve" (pi chat session 01a26abf-ffc9-7183-8cd3-baf23b3f5b45, 2026-12-13 ~11:30 local, message immediately following the orchestrator's two accept-gate screens: Leif's typed reply 'both approve' approving the q-20 implementation accept (and q-19's). Original scope-gate words 'both' were Leif's typed reply at ~10:15 local in the same session, re-confirmed 'yes both'; citation corrections are on the session timeline. Relayed by the GLM orchestrator seat, confirmed by Leif directly in the same chat); recorded by pi agent (GLM-5.3-Flash orchestrator seat, session 2026-12-13-tob20-morning-lessons-2); a relayed claim, not authenticated; the scoped review of the-morning-sweep-emits-a-process-lessons-in-force-block-in-the-morning-facts-from-open-process-classification-bugs-and was already current, so no review ran

## What was verified

- 1 earlier run of the cases below is kept in this story's receipts, not listed here.
- q-20 verified by the orchestrator: red-first 5 pins failed 5/5 vs nil stub then green; full suite 821/1 skip/0 failures exit 0; lint clean; MorningLessons.block absent-inputs=nil verified; leak guard omits path/host lines ^2026-12-13-q-20-verified-by-the-orchestrator-red-first-5-pins-failed-5-5
- Ran swift test --filter testCLIVersionLiteralAndTobKitVersionMatchThePinnedRelease for TC-core-version-single-constant: passed (exit 0). - 6ac20059a881; limits: outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected; inherited environment variables were not recorded ^2026-12-13-tc-core-version-single-constant-c12beb
- swift test -> 822 tests, 1 skipped, 0 failures, exit 0 (full suite, 2026-12-13, q-20 review-fix round: tob morning-lessons command surface + M3 leak-guard gaps; red-first 6 pins, 8 failures pre-implementation, exit 1 at 2026-12-13T18:02Z) ^2026-12-13-swift-test-822-tests-1-skipped-0-failures-exit-0-full-suite
- swift test -> 822 tests, 1 skipped, 0 failures, exit 0 (full suite, 2026-12-13, review round 2: tilde rule no longer over-matches ~digits (M1); percentDecoded decodes to a fixpoint bounded at 3 passes (L1); red-first 3 new pins, 6 tests/3 failures exit 1 at 2026-12-13T18:42Z) ^2026-12-13-swift-test-822-tests-1-skipped-0-failures-exit-0-full-suite-fd3f3d

## Bugs

None.

## Open threads

## Timeline

- 2026-12-13T15:56:01Z · start · intent → intent · q-20: morning lessons (TOB-20): the daily morning sweep reads open process-classification bugs and the week's learned journal posts and emits a 'process lessons in force' block in the morning facts; absent inputs mean an absent block; each lesson cites its bug's detection rule (symptom, expected), not the story ^t-ef1ac2
  - revision: a74ca448fdf7f93ad04d7a53fe759140ec347ffb
  - by: unknown agent (hc t1t7)
- 2026-12-13T17:08:05Z · gate-opened · intent → intent · q-20 scope approval: REQ-core-morning-lessons-1 (morning-facts block from open process bugs + week's learned posts; rule-not-story; leak-safe; absent-when-absent; MorningLessons.swift collector, daemon untouched) ^t-43e3a4
  - native_change: the-morning-sweep-emits-a-process-lessons-in-force-block-in-the-morning-facts-from-open-process-classification-bugs-and
  - revision: 8e92391fd9f807ef58a11c2cade18c740382ffd0
  - holds: intent
  - drives: approve
  - by: unknown agent (hc t1t7)
- 2026-12-13T17:15:13Z · gate-closed · intent → intent · q-20 scope approval: REQ-core-morning-lessons-1 (morning-facts block from open process bugs + week's learned posts; rule-not-story; leak-safe; absent-when-absent; MorningLessons.swift collector, daemon untouched) ^t-7a945a
  - native_change: the-morning-sweep-emits-a-process-lessons-in-force-block-in-the-morning-facts-from-open-process-classification-bugs-and
  - revision: 24d5de215130f93455357102bf4a42eaf2598c37
  - relayed_by:
    - decided_by: leif
    - words: both
    - where: pi chat session 01a26abf-ffc9-7183-8cd3-baf23b3f5b45, 2026-12-13 ~10:15 local — Leif's reply 'both' to the two scope-approval screens for q-19 (REQ-core-cli-update-1) and q-20 (REQ-core-morning-lessons-1); relayed by the GLM orchestrator seat
    - recorded_by: pi agent (GLM-5.3-Flash orchestrator seat, session 2026-12-13-tob20-morning-lessons-2)
    - summary_digest: 3e39898f87da75ebc33fd480f5e7278573a142446407ab215acd5e0e8606cb5c
    - list: e622134981aa
    - native: specsync change approve the-morning-sweep-emits-a-process-lessons-in-force-block-in-the-morning-facts-from-open-process-classification-bugs-and
    - actor: 0xLeif
  - by: unknown agent (hc t1t7)
- 2026-12-13T17:15:36Z · direct-native-write · intent → intent · the-morning-sweep-emits-a-process-lessons-in-force-block-in-the-morning-facts-from-open-process-classification-bugs-and's lifecycle records changed outside Chough: state.json changed, verification.json added, verification-attempts.json added; state approved → verifying ^t-81ffb5
  - native_change: the-morning-sweep-emits-a-process-lessons-in-force-block-in-the-morning-facts-from-open-process-classification-bugs-and
  - revision: ea8cc7573d937a8bae14ac736d3cbadc6cbf1c13
  - direct_write:
    - change: the-morning-sweep-emits-a-process-lessons-in-force-block-in-the-morning-facts-from-open-process-classification-bugs-and
    - files:
      - state.json: changed
      - verification.json: added
      - verification-attempts.json: added
    - before_state: approved
    - after_state: verifying
  - by: unknown agent (hc t1t7)
- 2026-12-13T17:15:36Z · advance · intent → design ·  ^t-a64e06
  - native_change: the-morning-sweep-emits-a-process-lessons-in-force-block-in-the-morning-facts-from-open-process-classification-bugs-and
  - revision: ea8cc7573d937a8bae14ac736d3cbadc6cbf1c13
  - by: unknown agent (hc t1t7)
- 2026-12-13T17:15:40Z · advance · design → plan ·  ^t-381275
  - native_change: the-morning-sweep-emits-a-process-lessons-in-force-block-in-the-morning-facts-from-open-process-classification-bugs-and
  - revision: ea8cc7573d937a8bae14ac736d3cbadc6cbf1c13
  - by: unknown agent (hc t1t7)
- 2026-12-13T17:15:46Z · advance · plan → build · native:verifying ^t-d741bd
  - native_change: the-morning-sweep-emits-a-process-lessons-in-force-block-in-the-morning-facts-from-open-process-classification-bugs-and
  - gate: native:verifying
  - revision: ea8cc7573d937a8bae14ac736d3cbadc6cbf1c13
  - by: unknown agent (hc t1t7)
- 2026-12-13T17:15:51Z · advance · build → test · native:verifying ^t-890d1d
  - native_change: the-morning-sweep-emits-a-process-lessons-in-force-block-in-the-morning-facts-from-open-process-classification-bugs-and
  - gate: native:verifying
  - revision: ea8cc7573d937a8bae14ac736d3cbadc6cbf1c13
  - by: unknown agent (hc t1t7)
- 2026-12-13T17:16:30Z · advance · test → accept · native:verifying ^t-faf92e
  - native_change: the-morning-sweep-emits-a-process-lessons-in-force-block-in-the-morning-facts-from-open-process-classification-bugs-and
  - gate: native:verifying
  - revision: eb39340ebe351358b3be931576fb117eb77c5b8e
  - by: unknown agent (hc t1t7)
- 2026-12-13T17:16:37Z · gate-opened · accept → accept · Implementation review of the-morning-sweep-emits-a-process-lessons-in-force-block-in-the-morning-facts-from-open-process-classification-bugs-and ^t-86a1d8
  - native_change: the-morning-sweep-emits-a-process-lessons-in-force-block-in-the-morning-facts-from-open-process-classification-bugs-and
  - revision: eb39340ebe351358b3be931576fb117eb77c5b8e
  - holds: accept
  - drives: review
  - by: unknown agent (hc t1t7)
- 2026-12-13T17:16:37Z · gate-opened · accept → accept · Implementation review of tob-updates-itself-from-github-releases-with-sha-256-verification-checks-passively-once-a-day-with-a-non-blocking-hint ^t-1510e4
  - native_change: the-morning-sweep-emits-a-process-lessons-in-force-block-in-the-morning-facts-from-open-process-classification-bugs-and
  - revision: eb39340ebe351358b3be931576fb117eb77c5b8e
  - holds: accept
  - drives: review
  - by: unknown agent (hc t1t7)
- 2026-12-13T17:49:44Z · correction · accept → accept · Citation precision correction (Leif confirmed 2026-12-13 in this pi chat: 'yes both'): the recorded words 'both' were Leif's typed reply in pi chat session 01a26abf-ffc9-7183-8cd3-baf23b3f5b45, the message immediately following the orchestrator's two scope-approval screens for q-19 (REQ-core-cli-update-1) and q-20 (REQ-core-morning-lessons-1), ~10:15 local 2026-12-13. Leif re-confirmed verbatim 'yes both' when asked whether 'both' was his yes to both definition gates — so this gate's approval is Leif's own typed yes, not an orchestrator decision. Decision, actor and digest stand; the where-line now carries the message-level citation. Confirmed directly to the recording agent (GLM orchestrator seat). ^t-71aeb3
  - corrects: ^t-7a945a
  - by: unknown agent (hc t1t7)
- 2026-12-13T19:08:53Z · gate-closed · accept → accept · Implementation review of tob-updates-itself-from-github-releases-with-sha-256-verification-checks-passively-once-a-day-with-a-non-blocking-hint ^t-c43986
  - native_change: the-morning-sweep-emits-a-process-lessons-in-force-block-in-the-morning-facts-from-open-process-classification-bugs-and
  - revision: df2b85e911f55d5fed7e02eaa0d9d300eaddcb74
  - relayed_by:
    - decided_by: leif
    - words: both approve
    - where: pi chat session 01a26abf-ffc9-7183-8cd3-baf23b3f5b45, 2026-12-13 ~11:30 local — Leif's typed reply 'both approve' to the orchestrator's two accept-gate screens; this q-19 review gate landed on this checkout's active session by mistake (the q-19 session's own copy already closed it through its ship); Leif's words cover it — pass; relayed by the GLM orchestrator seat
    - recorded_by: pi agent (GLM-5.3-Flash orchestrator seat)
    - native: specsync change review the-morning-sweep-emits-a-process-lessons-in-force-block-in-the-morning-facts-from-open-process-classification-bugs-and
    - actor: 0xLeif
  - by: unknown agent (hc t1t7)
- 2026-12-13T19:09:38Z · gate-closed · accept → accept · Implementation review of the-morning-sweep-emits-a-process-lessons-in-force-block-in-the-morning-facts-from-open-process-classification-bugs-and ^t-97555f
  - native_change: the-morning-sweep-emits-a-process-lessons-in-force-block-in-the-morning-facts-from-open-process-classification-bugs-and
  - revision: 43a92157e8930da9cc274cceb84ed6987cc3ef3d
  - relayed_by:
    - decided_by: leif
    - words: both approve
    - where: pi chat session 01a26abf-ffc9-7183-8cd3-baf23b3f5b45, 2026-12-13 ~11:30 local, message immediately following the orchestrator's two accept-gate screens: Leif's typed reply 'both approve' approving the q-20 implementation accept (and q-19's). Original scope-gate words 'both' were Leif's typed reply at ~10:15 local in the same session, re-confirmed 'yes both'; citation corrections are on the session timeline. Relayed by the GLM orchestrator seat, confirmed by Leif directly in the same chat
    - recorded_by: pi agent (GLM-5.3-Flash orchestrator seat, session 2026-12-13-tob20-morning-lessons-2)
    - summary_digest: 5a5c243a678b003c8eee4aa16ad62234305f5b2eb3dcf11a5931e7f2aeb739a7
    - list: 706dd1e12dee
  - by: unknown agent (hc t1t7)
- 2026-12-13T19:09:39Z · advance · accept → done · native:archived ^t-0942c7
  - native_change: the-morning-sweep-emits-a-process-lessons-in-force-block-in-the-morning-facts-from-open-process-classification-bugs-and
  - gate: native:archived
  - revision: 43a92157e8930da9cc274cceb84ed6987cc3ef3d
  - by: unknown agent (hc t1t7)

Closed 2026-12-13: done.

## Receipts

```yaml
receipts:
  - id: 2026-12-13-q-20-verified-by-the-orchestrator-red-first-5-pins-failed-5-5
    claim: "q-20 verified by the orchestrator: red-first 5 pins failed 5/5 vs nil stub then green; full suite 821/1 skip/0 failures exit 0; lint clean; MorningLessons.block absent-inputs=nil verified; leak guard omits path/host lines"
    result: passed
    revision: 8e92391fd9f807ef58a11c2cade18c740382ffd0
    environment: macOS arm64, swift 6, full suite
    content: 9138450ceff95da2c2eb9e56a496ccd5b1ee41ac616ef88cf20b8b6e8e648fbd
    criteria: TOB-20
    observed: 2026-12-13T17:08:16Z
    actor: unknown agent (hc t1t7)
  - id: 2026-12-13-tc-core-version-single-constant
    claim: "Ran swift test --filter testCLIVersionLiteralAndTobKitVersionAreBothThreePointOneAndMatch for TC-core-version-single-constant: failed (exit 0)."
    result: failed
    command: swift test --filter testCLIVersionLiteralAndTobKitVersionAreBothThreePointOneAndMatch
    revision: ea8cc7573d937a8bae14ac736d3cbadc6cbf1c13
    environment: macOS arm64, swift 6, main suite
    content: f62f0e95d2a08b4af97290232d8f152bf3a300513ed0d208abf7dd043edddbca
    fingerprint: sha256:0e4a65e1295c20783a183e3b7cce6e682c12d2c315749db4ec3484ef638c0022
    case: TC-core-version-single-constant
    case_digest: f3a2a5c43d20b9c5f7592fe2b5d6cc0e78ca6379b0946c68b4fb7d5ed0cdb2b5
    criteria: TOB-1, TOB-7
    requirements: REQ-core-1
    limitations: "expected output missing: \"Executed 1 test, with 0 failures\"; outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected; inherited environment variables were not recorded"
    observed: 2026-12-13T17:16:07Z
    duration_seconds: 3
    actor: unknown agent (hc t1t7)
  - id: 2026-12-13-tc-core-version-single-constant-c12beb
    claim: "Ran swift test --filter testCLIVersionLiteralAndTobKitVersionMatchThePinnedRelease for TC-core-version-single-constant: passed (exit 0)."
    result: passed
    command: swift test --filter testCLIVersionLiteralAndTobKitVersionMatchThePinnedRelease
    revision: ea8cc7573d937a8bae14ac736d3cbadc6cbf1c13
    environment: macOS arm64, swift 6, main suite
    content: f62f0e95d2a08b4af97290232d8f152bf3a300513ed0d208abf7dd043edddbca
    fingerprint: sha256:6ac20059a881143e102e9c82ec8e095ff3ac5a3f5f8b2634cd69d0a830d7d825
    case: TC-core-version-single-constant
    case_digest: 7bf71fdb303ed4acea967ccf4e511f7a72ff084fbca0bda230dd33f0bb67f868
    criteria: TOB-1, TOB-7
    requirements: REQ-core-1
    limitations: outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected; inherited environment variables were not recorded
    observed: 2026-12-13T17:16:19Z
    duration_seconds: 2
    actor: unknown agent (hc t1t7)
  - id: 2026-12-13-swift-test-822-tests-1-skipped-0-failures-exit-0-full-suite
    claim: "swift test -> 822 tests, 1 skipped, 0 failures, exit 0 (full suite, 2026-12-13, q-20 review-fix round: tob morning-lessons command surface + M3 leak-guard gaps; red-first 6 pins, 8 failures pre-implementation, exit 1 at 2026-12-13T18:02Z)"
    result: passed
    revision: eb39340ebe351358b3be931576fb117eb77c5b8e
    environment: local
    content: 2fc6313ab05b7560fd075186f32a43a49745baa09a41032a4ede2eb3a7c15907
    criteria: TOB-20
    observed: 2026-12-13T18:12:56Z
    actor: unknown agent (hc t1w3)
  - id: 2026-12-13-swift-test-822-tests-1-skipped-0-failures-exit-0-full-suite-fd3f3d
    claim: "swift test -> 822 tests, 1 skipped, 0 failures, exit 0 (full suite, 2026-12-13, review round 2: tilde rule no longer over-matches ~digits (M1); percentDecoded decodes to a fixpoint bounded at 3 passes (L1); red-first 3 new pins, 6 tests/3 failures exit 1 at 2026-12-13T18:42Z)"
    result: passed
    revision: 6769aeee34b4bfa4ecd7b85fc5f782914d34da4a
    environment: local
    content: 2362e04893fdc09a484dfe90e16a6cd7e98646c92103d5f179c8b315de786b73
    criteria: TOB-20
    observed: 2026-12-13T18:46:08Z
    actor: unknown agent (hc t1w3)
```
