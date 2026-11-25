---
change: comfyui-backed-image-commands-stop-their-own-queued-prompt-on-cancel-or-timeout-and-never-touch-another-client-s-job
---

## Tasks

- [ ] T1 `ComfyUIQueueInfo` decoders (`GET /queue`: `queue_running` /
      `queue_pending`, prompt_id at index 1)
- [ ] T2 `ComfyUIClient.stopPrompt(promptId:clientId:)` — primary
      `POST /api/jobs/{prompt_id}/cancel`; 404 fallback: targeted
      `POST /interrupt {"prompt_id": …}` for the running job, plain
      left-pending warning otherwise; never a global interrupt, never an
      index delete
- [ ] T3 `waitForPrompt` gains `clientId` + `shouldStop`; stop-before-
      throw on timeout and on stop; `.cancelled(promptId)` error case;
      normal completion sends no stop request
- [ ] T4 `SignalWatch` in `Sources/TobKit/Shell.swift` (arm/current/
      forward(to:)/disarm), sharing the q-3-1 handler infrastructure
- [ ] T5 `runComfyUIImageGeneration`: arm the watch, wire `shouldStop`,
      cancelled line + exit 128+signum, timeout line extended with the
      stop outcome
- [ ] T6 `Image3D`: arm the watch, 3d wait loop cancelled/timeout stop,
      restyle pid forwarding + 128+signum propagation from the child
- [ ] T7 Tests: stubbed-transport stop tests (own-id only, foreign jobs
      untouched), timeout/cancel stop-before-throw, old-input unchanged,
      SignalWatch unit; `swift build && swift test` green; `fledge run
      build` and `fledge run test-pi` pass
