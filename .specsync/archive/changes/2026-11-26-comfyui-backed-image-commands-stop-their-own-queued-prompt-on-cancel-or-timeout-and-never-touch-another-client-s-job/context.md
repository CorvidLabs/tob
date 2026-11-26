---
change: comfyui-backed-image-commands-stop-their-own-queued-prompt-on-cancel-or-timeout-and-never-touch-another-client-s-job
artifact: context
---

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
