# Lesson bundle: comfyui-backed-image-commands-stop-their-own-queued-prompt-on-cancel-or-timeout-and-never-touch-another-client-s-job

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: ComfyUI-backed image commands stop their own queued prompt on cancel or timeout, and never touch another client's job
- **Kind**: Feature
- **Specs**: core, image
- **Paths**: Sources/<redacted:host-name>/<redacted:host-name>.swift, Sources/<redacted:host-name>/Image3D.swift, Sources/TobKit/ComfyUI.swift, Sources/TobKit/Shell.swift, Tests/TobKitTests/ComfyUITests.swift, Tests/TobKitTests/ComfyUIFixtures.swift
- **Acceptance**: On timeout (--timeout) or cancel (SIGTERM/SIGINT to the command), 'image generate --backend comfyui' and 'image 3d' tell ComfyUI to stop the job they queued, addressed strictly by their own prompt_id: a running job is interrupted and a pending job is dequeued, and requests for one prompt_id never name or touch another client's job (verified against a stubbed transport whose fixtures include a foreign client's running and pending jobs). On cancel the command exits 128+signum (130/143) with one plain stderr line; on timeout it keeps the existing plain line and exit 1, now with the stop outcome in that line. A job that finishes normally is unaffected: the wait returns, no stop request is sent, exit 0. The stop is best-effort: a failed stop request does not mask the timeout/cancel itself; a server without the cancel endpoint gets the targeted /interrupt fallback for running jobs and a plain warning for pending ones.

## Evidence

- Verification commit: `4375b6a52e30ddcabcc2375a9422d58c8cf56e9c`
- Base commit: `4f2dfd76e7467ee80cf91269dd49c39b3c554d4c`
- Verified by: `specsync check --spec core --spec image`

## From the change's context.md

# Context

Quest q-3 ("Cancelling an image stops the work: Pi Esc, SIGTERM to tob, and
--timeout"), subquest q-3-2. Today the ComfyUI-backed paths —
`image generate --backend comfyui` (`runComfyUIImageGeneration` in the CLI
main source) and `image 3d` (`Image3D.run`'s inline wait loop) — queue a
prompt with `client_id "tob"` and poll `GET /history/<prompt_id>` until
done. Two gaps:

1. **Timeout leaves the job running.** When the wait budget expires
   (`--timeout`, default 1800 s) the command prints "timed out after N
   seconds" and exits 1, but the ComfyUI job keeps running to completion on
   the GPU; the finished result later lands in ComfyUI's output folder.
2. **Cancel leaves the job running.** A SIGTERM/SIGINT that reaches the
   command (an orchestrator kill, or the Pi `/image` Esc handler's
   `child.kill("SIGTERM")`) terminates the process mid-poll; nothing tells
   ComfyUI to stop the job.

Server facts (verified against this Mac's ComfyUI v0.46.0,
`~/ComfyUI/server.py`, which is clean upstream at v0.46.0):

- `POST /api/jobs/{job_id}/cancel` (v0.46 upstream) cancels one job by
  prompt_id regardless of state: running → `interrupt_if_running(prompt_id)`
  (atomic, scoped to that prompt), pending → `delete_queue_item` matched by
  prompt_id, finished/unknown → no-op. Idempotent: 200
  `{"cancelled": true|false}`, no 404. This is the primary stop mechanism:
  it names exactly one prompt_id, so it cannot touch another client's job.
- `POST /interrupt` with `{"prompt_id": …}` interrupts only when that
  prompt is the running one; **without a prompt_id it is a global
  interrupt** and must never be sent.
- `GET /queue` returns `queue_running` / `queue_pending`, each a list of
  `[number, prompt_id, prompt, extra_data, outputs_to_execute]`.

Constraints: TOB-2 (stable non-interactive output, non-zero exit), TOB-6
(one plain line that says what to do next — including when the stop itself
failed), TOB-9 (tests through the established stubbed-transport fake
object, `ComfyUIURLProtocol` + `ComfyUIClient(baseURL:session:)` injection;
no mock servers). Subquest q-3-1 (parallel change, defined first in this
quest) adds the SIGTERM/SIGINT forwarding helper and the 128+signum exit
convention used here; the Pi `/image` process-group kill is q-3-3.

For a session picking this up mid-flight: the affected-path entries for the
two CLI files use the redacted form required by the chough leak guard on
this Mac (host name equals the repo's CLI directory name; known open chough
bug; Leif's option-1 ruling, commit 9a033d4). The real paths are the CLI
main source (`Sources/tob/Tob.swift`) and `Sources/tob/Image3D.swift`.

## From the change's design.md

# Design

## The one invariant

A request the stop path sends is addressed to the command's own
prompt_id — in the URL (`/api/jobs/{prompt_id}/cancel`) or the `prompt_id`
body field (`/interrupt`). It never addresses "the queue", "the running
prompt" (global form), or an index. This invariant is what makes
"never touch another client's job" true by construction, not by
discipline; the tests pin it against fixtures containing a foreign
client's running and pending jobs.

## Stop semantics (server side, verified on this Mac's v0.46.0)

- `POST /api/jobs/{prompt_id}/cancel`: state-agnostic, idempotent,
  200 `{"cancelled": bool}`; matched by prompt_id server-side
  (running → `interrupt_if_running`, pending → `delete_queue_item` by
  prompt_id match). Primary path.
- `POST /interrupt {"prompt_id": …}`: interrupts only if that prompt is
  the running one; without the field it is a **global** interrupt — the
  one request shape the client is forbidden to send.
- `GET /queue`: `queue_running` / `queue_pending`, entries
  `[number, prompt_id, prompt, extra_data, outputs_to_execute]`; used
  only to classify the own job in the fallback path.

## Client API

```swift
public struct StopReport: Sendable {
    public let cancelled: Bool   // the server confirmed a cancel was dispatched
    public let note: String?     // human line fragment: stopped / left-pending / unreachable
}

extension ComfyUIClient {
    public func stopPrompt(promptId: String, clientId: String) async throws -> StopReport
    public func waitForPrompt(
        promptId: String,
        clientId: String,            // used only to address the stop
        timeoutSeconds: Int,
        shouldStop: (() -> Bool)? = nil,   // nil: today's behaviour
        onProgress: (@Sendable (Double) -> Void)? = nil
    ) async throws -> ComfyUIHistoryEntry
}

public enum ComfyUIClientError {
    // existing: unreachable(String), httpError(Int, String), timedOut(String)
    case cancelled(String)           // the command asked to stop; the wait ended early
}
```

`stopPrompt` flow: try `/api/jobs/{promptId}/cancel` → decode
`cancelled` → done. On 404: `GET /queue`; own id running → targeted
`/interrupt`; own id pending → no request, `note` = left-pending (the
pending job on an old server is left to the user with a plain notice —
an index delete there carries a snapshot race the invariant will not
take); own id nowhere → no-op report. Other transport errors rethrow;
callers treat the stop as best-effort.

`waitForPrompt` loop order: `shouldStop` check (→ stop → `.cancelled`) →
poll history → deadline check (→ stop → `.timedOut`). Stop failures are
captured into the report/note, never propagated in place of the primary
error. Normal completion: no stop request, no new output.

## Signal layer

`SignalWatch` (Shell.swift, sharing the q-3-1 helper's handler
infrastructure): `arm() -> Token`; `Token.current()` → first signum
(0/2/15), readable async-signal-safe; `Token.forward(to pid: Int32)`
registers a child the handler also signals (used for `image 3d`'s
restyle subprocess); `disarm()` restores saved dispositions. Handler
body: set signum, `kill(fwdPid, sig)` — nothing else.

Command layer (both commands): arm → wait with `shouldStop: { token.current() != 0 }`
→ on `.cancelled`: one plain stderr line
(`[tob image] cancelled by SIGTERM; ComfyUI job <id> stopped` /
`…stop failed: <reason>` / `…ComfyUI unreachable — the job may still be
running; cancel it in ComfyUI`) and exit `128 + signum`. On
`.timedOut`: today's line + stop outcome, exit 1. Poll cadence is 2 s, so
a cancel lands within ~2 s.

## Exit and line table

| Event | Line (stderr, one) | Exit |
|---|---|---|
| job succeeds | (unchanged, child prints saved line) | 0 |
| job fails in ComfyUI | (unchanged failure reason line) | 1 |
| timeout | `timed out after N seconds …; job <id> stopped` / `…left running — cancel it in ComfyUI` | 1 |
| SIGTERM | `cancelled by SIGTERM; job <id> stopped` / stop-failed variant | 143 |
| SIGINT | `cancelled by SIGINT; job <id> stopped` / stop-failed variant | 130 |
| poll failures ×5 (server down) | (unchanged) — no stop attempted, server unreachable | 1 |

## Rejected alternatives

- **`DELETE /queue` / index deletes:** global or snapshot-raced; can hit
  a foreign job. Rejected.
- **client_id-scoped interrupt:** the v0.46 API scopes by prompt_id, not
  client_id; and `client_id "tob"` is shared by concurrent tob commands,
  so a client-scoped stop would be cross-tob, not just cross-client.
  prompt_id addressing is strictly better.
- **WebSocket cancellation / long-poll:** the poll loop is the existing
  contract (2 s cadence, progress lines); adding a second transport is
  out of scope for the behaviour this quest needs.
- **Killing the ComfyUI server process:** stops every client's job.
  Rejected by the quest's own title.

## From the change's testing.md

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

## Where these lessons go

- `specs/core/context.md`
- `specs/image/context.md`
