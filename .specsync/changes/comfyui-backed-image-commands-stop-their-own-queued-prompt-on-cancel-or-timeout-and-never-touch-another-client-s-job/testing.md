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

Full gate: `swift build && swift test` (whole suite), `fledge run build`,
`fledge run test-pi` (unaffected — the Pi extension is not touched here).
