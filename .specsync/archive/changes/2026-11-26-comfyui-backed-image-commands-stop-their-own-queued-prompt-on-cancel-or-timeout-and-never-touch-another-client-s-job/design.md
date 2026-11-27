---
change: comfyui-backed-image-commands-stop-their-own-queued-prompt-on-cancel-or-timeout-and-never-touch-another-client-s-job
artifact: design
---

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
