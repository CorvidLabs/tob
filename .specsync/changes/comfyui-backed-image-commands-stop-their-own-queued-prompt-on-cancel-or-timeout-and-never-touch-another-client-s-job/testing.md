---
change: comfyui-backed-image-commands-stop-their-own-queued-prompt-on-cancel-or-timeout-and-never-touch-another-client-s-job
artifact: testing
---

# Testing

All HTTP-level tests use the established fake object: the stubbed
`URLProtocol` transport behind `ComfyUIClient(baseURL:session:)`
(`ComfyUIURLProtocol` in `ComfyUITests.swift`), with the request recorder
asserting the exact set of paths and bodies — no mock servers.

- **stopPrompt, primary path:** fixture queue with a foreign client's
  running job and a foreign client's pending job plus the own prompt_id.
  `stopPrompt` sends exactly `POST /api/jobs/<own-id>/cancel` (decoded
  `{"cancelled": true}`) and nothing else; the report says cancelled. A
  second case gets `{"cancelled": false}` (job already finished) — no-op
  report, no extra requests. The foreign ids appear in no request path or
  body (R4).
- **stopPrompt, 404 fallback:** `/api/jobs/…` returns 404; the `/queue`
  fixture shows the own id running → exactly `POST /interrupt` with body
  `{"prompt_id": own-id}` (assert the body carries the prompt_id — the
  global form must be impossible). A second fixture shows the own id only
  in `queue_pending` → no further requests, report note says left-pending.
- **waitForPrompt timeout stops the job:** `/history/<own-id>` always
  answers `{}` (not done) with a 1–2 s budget; the stub records exactly
  one `/api/jobs/<own-id>/cancel` before `.timedOut` is thrown.
- **waitForPrompt cancel:** `shouldStop` flips true after the first poll;
  the stop request is made and `.cancelled(own-id)` is thrown.
- **Old input unchanged:** a job that finishes on the second poll returns
  its entry with no stop request sent; the existing wait-error-kind tests
  (unreachable / httpError / timedOut on poll failures) stay green with
  their current expectations.
- **SignalWatch unit:** `arm()`; `kill(getpid(), SIGTERM)` →
  `current() == 15`; a follow-up SIGINT does not overwrite the first;
  `disarm()` restores the default dispositions (verified by re-arming and
  observing).
- **Live acceptance (quest-level, at ship time — recorded in this file
  then, not faked in unit tests):** on the real ComfyUI, queue a foreign
  job (e.g. from the ComfyUI UI) and a tob job; SIGTERM the command
  mid-generation → the tob job is interrupted (history status), the
  foreign job still runs to completion; same for `image 3d`; and
  `--timeout 5` on a long generation leaves the tob job stopped and the
  foreign job untouched. Commands and output go here.

## Requirement evidence

| Requirement | Evidence |
|-------------|----------|
| REQ-core-27 | `swift test` 159/0: `ComfyUITests.testSignalWatchRecordsTheFirstSignumAndRestoresDispositions` arms `SignalWatch`, sends a real `kill(getpid(), SIGTERM)` to the test process and reads signum 15; a follow-up `kill(getpid(), SIGINT)` does not overwrite it (`current()` stays 15); `disarm()` restores the previous disposition — a marker handler installed before arming runs on the next SIGTERM and the disarmed watch no longer records. Dispositions are saved with `sigaction` and restored as-is (the same save/restore the q-3-1 helper uses). `ComfyUITests.testSignalExitCodeForSignalledChild` pins the 128+signum mapping for both the mapped child exit (143/130) and the raw-signum startup-window exit (15/2), and the nil cases. |
| REQ-core-28 | `swift test` 159/0: stubbed-transport tests with a fixture queue carrying a foreign running and pending job (`ComfyUIFixtures.queueWithForeignJobs`) assert every stop request names only the own prompt id — `testStopPromptPrimaryPathNamesOnlyTheOwnPromptId` (exactly `POST /api/jobs/own-1/cancel`, one request), `testStopPrompt404FallbackInterruptsTheRunningOwnJob` (`/queue` snapshot + targeted `POST /interrupt` whose body carries `prompt_id: own-running`; the global form is impossible because the body always carries the id), `testStopPrompt404FallbackLeavesAPendingOwnJobWithoutDeleting` (no interrupt, no delete; plain left-pending notice naming the job), `testStopPrompt404FallbackIsANoOpWhenTheJobIsGone`; `testWaitForPromptStopsBeforeThrowingOnTimeout` and `testWaitForPromptStopsBeforeThrowingOnShouldStop` send the stop before throwing (`timedOut` keeps exit 1 with the stop outcome in the line; the cancelled path exits 128+signum in `runComfyUIImageGeneration` and the `Image3D` wait loop, which also forwards signals to the restyle child pid and propagates its 128+signum exit). Old input unchanged: `testWaitForPromptPollsUntilTheJobSucceeds` / `testWaitForPromptSendsNoStopWhenTheJobComposesNormally` (no stop request on a normal completion) and the existing wait-error-kind tests stay green. |
| REQ-image-10 | `swift test` 159/0: the same stubbed-transport stop tests pin the client contract — primary path `POST /api/jobs/{prompt_id}/cancel` (state-agnostic, decoded `{"cancelled": bool}`); on HTTP 404 the `GET /queue` snapshot drives a targeted `POST /interrupt` with the own prompt id in the body for a running job and no request for a pending job (plain notice); `testQueueDecoderReadsPromptIdsOfRunningAndPendingEntries` pins the `queue_running` / `queue_pending` prompt-id decoding; no request path or body ever names a foreign prompt id; `testStopPromptThrowsOnATransportFailureOtherThanThe404Fallback` pins that other transport failures throw so the caller folds them into its plain line; `waitForPrompt` takes the client id and the stop predicate, stops before throwing on timeout and on the predicate flip, and sends no stop request on normal completion; existing error kinds (`unreachable`, `httpError`, `timedOut`) keep their meanings (`testWaitForPromptDistinguishesTimeoutUnreachableAndHTTPErrors` unchanged and green). Live acceptance with a foreign job on the real ComfyUI is a ship-time step, recorded here then. |

Full gate: `swift build && swift test` (whole suite), `fledge run build`,
`fledge run test-pi` (unaffected — the Pi extension is not touched here).
