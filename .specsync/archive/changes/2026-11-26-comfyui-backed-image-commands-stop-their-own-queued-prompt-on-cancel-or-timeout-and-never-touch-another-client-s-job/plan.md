---
change: comfyui-backed-image-commands-stop-their-own-queued-prompt-on-cancel-or-timeout-and-never-touch-another-client-s-job
artifact: plan
---

# Plan

## Approach

### `Sources/TobKit/ComfyUI.swift`

- `ComfyUIClient.stopPrompt(promptId: String, clientId: String) async throws
  -> StopReport` — `StopReport { cancelled: Bool; note: String? }`.
  1. `POST /api/jobs/{promptId}/cancel` → 200 `{"cancelled": true|false}`
     → done (state-agnostic: running and pending both handled, matched by
     prompt_id server-side).
  2. On HTTP 404 (server without the v0.46 jobs API): snapshot `GET
     /queue`; if the own prompt_id is in `queue_running` → `POST
     /interrupt` with body `{"prompt_id": promptId}` (targeted only — the
     global form is never sent); if it is in `queue_pending` → no request,
     `note` says the pending job was left running and names it; if
     nowhere → `cancelled == false`, no-op report.
  3. Other errors (unreachable, non-2xx) → rethrow; the caller treats the
     stop as best-effort and folds the failure into its plain line.
- `waitForPrompt(promptId:clientId:timeoutSeconds:shouldStop:onProgress:)`
  — gains `clientId` (used only for the stop call) and
  `shouldStop: (() -> Bool)? = nil`. Each loop iteration checks `shouldStop`
  first: if set, `stopPrompt` (best-effort, `try?`) then throw the new
  `.cancelled(promptId)`. The deadline path calls `stopPrompt` before
  throwing `.timedOut` (payload shape may gain the stop note; the existing
  `.timedOut` matches keep compiling for the job-id payload). The
  normal-completion path sends no stop request.
- `ComfyUIClientError` gains `case cancelled(String)` with a plain
  description. New `ComfyUIQueueInfo`/entry decoders for `GET /queue`
  (two arrays of `[Int, String, ...]`-ish entries; only `prompt_id` at
  index 1 is needed).

### `Sources/TobKit/Shell.swift`

- Public `SignalWatch` primitive (extracted from / beside the q-3-1
  forwarding helper, reusing the same handler infrastructure):
  `SignalWatch.arm() -> Token`; `Token.current()` reads the first received
  SIGTERM/SIGINT signum (0/2/15) in an async-signal-safe way;
  `Token.forward(to pid: Int32)` registers a child pid the handler also
  signals; `Token.disarm()` restores the saved dispositions. The handler
  body stays limited to `kill()` + setting the signum.

### CLI main source (diffusers/comfyui dispatch, `runComfyUIImageGeneration`)

- Arm the `SignalWatch` around the queue+wait; pass `shouldStop` (reads
  the token) into `waitForPrompt`.
- On `.cancelled`: one plain stderr line
  (`[tob image] cancelled by SIGTERM; ComfyUI job <id> stopped` — or
  `…stop failed: <reason>` / `…ComfyUI unreachable, job may still be
  running`) and `throw ExitCode(128 + signum)`.
- On `.timedOut`: the existing line, extended with the stop outcome
  (`; ComfyUI job <id> stopped` / `; the job was left running — cancel it
  in ComfyUI`), still exit 1.

### `Sources/tob/Image3D.swift`

- Arm the `SignalWatch` for the whole run; the inline 3d wait loop checks
  the token each iteration and follows the same cancelled path
  (stop → line → 128+signum). The timeout path calls `stopPrompt` before
  the existing line + exit 1; the 5-consecutive-failure (server down) path
  keeps its behaviour — the server is unreachable, so no stop is attempted
  and the line says so (it already does).
- Restyle step: register the restyle subprocess pid for forwarding while
  it runs (token.forward(to:)); if the signal-terminated child exits
  128+signum, the command exits with that same code and one plain line
  instead of the generic restyle-failure line.

## Out of scope

- The Pi `/image` extension process-group kill and its extension test
  (q-3-3).
- The diffusers backend's signal forwarding (q-3-1) — consumed here, not
  re-implemented.
- Per-call client ids: both call sites keep queueing with `client_id
  "tob"` (the stop is addressed by prompt_id, so the shared client id does
  not weaken the never-touch-another-job guarantee).
- A whole-queue or index-based cancel API on the client side (rejected:
  index races and global scope could hit another client's job).
- Changing `runLocalSubprocess`'s watchdog (already SIGTERMs its child at
  timeout; with q-3-1 that child already forwards).

## Steps

1. `ComfyUIQueueInfo` decoders + `stopPrompt` with the /api/jobs primary
   path and the 404 fallback (targeted /interrupt, pending warning).
2. `waitForPrompt` gains `clientId` + `shouldStop`; stop-before-throw on
   timeout and cancel; `.cancelled` error case.
3. `SignalWatch` in `Shell.swift` (share the handler infrastructure with
   the q-3-1 helper).
4. `runComfyUIImageGeneration`: arm the watch, wire `shouldStop`, add the
   cancelled/timeout stop-outcome lines and exit codes.
5. `Image3D`: arm the watch, wire the 3d wait loop, restyle pid
   forwarding + 128+signum propagation.
6. Tests (below); `swift build && swift test` green; `fledge run build`
   and `fledge run test-pi` pass.

## Risks

- **TOCTOU in the 404 fallback:** the `GET /queue` snapshot and the
  targeted `/interrupt` are separate requests. Accepted: the interrupt
  still requires `prompt_id == the running prompt` server-side (v0.45+
  skips otherwise), and this path only runs on servers without
  /api/jobs — not this Mac's v0.46.0. The pending-on-old-server case is
  deliberately a plain warning, not a risky index delete.
- **Stop failure must not mask the real outcome:** `stopPrompt` failures
  are captured as a note on the report / folded into the existing line;
  the timeout, cancel or job-failure exit is always the one that stands.
- **Signal latency:** the wait loops poll every 2 s, so a cancel takes
  effect within ~2 s of the signal. Documented in the delta; not a
  problem (the GPU work stops shortly after).
- **Two concurrent tob jobs:** `client_id "tob"` is shared, but the stop
  is addressed by prompt_id, so each command stops only its own job.
- **v0.46 endpoint stability:** `/api/jobs/{id}/cancel` is upstream
  (verified clean at v0.46.0 on this Mac); the 404 fallback covers older
  servers.

## Constraints consulted

- TOB-6: every stop outcome (stopped, stop-failed, left-pending,
  unreachable) ends in one plain line that says what to do next.
- TOB-9 / house rule: no mock servers — the established
  `ComfyUIURLProtocol` stubbed transport (fake object in the test) is the
  test rig; the live-cancel acceptance is a quest-level step at ship time
  (real ComfyUI, foreign job present), recorded in testing.md then.
- The never-global-interrupt rule comes from the v0.46 `server.py`
  semantics (no `prompt_id` in the body = global interrupt).
- Chough leak guard (REQ-records-006): affected-path entries for the two
  CLI files use the redacted form (Leif's option-1 ruling, 9a033d4).
