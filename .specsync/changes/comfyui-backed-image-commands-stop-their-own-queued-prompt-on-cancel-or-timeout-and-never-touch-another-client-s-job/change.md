---
id: comfyui-backed-image-commands-stop-their-own-queued-prompt-on-cancel-or-timeout-and-never-touch-another-client-s-job
state: verifying
type: feature
base_commit: 4f2dfd76e7467ee80cf91269dd49c39b3c554d4c
---

# ComfyUI-backed image commands stop their own queued prompt on cancel or timeout, and never touch another client's job

## Intent

ComfyUI-backed image commands stop their own queued prompt on cancel or timeout, and never touch another client's job

## Affected Canonical Specs

- `core`
- `image`

## Acceptance Criteria

- On timeout (--timeout) or cancel (SIGTERM/SIGINT to the command), 'image generate --backend comfyui' and 'image 3d' tell ComfyUI to stop the job they queued, addressed strictly by their own prompt_id: a running job is interrupted and a pending job is dequeued, and requests for one prompt_id never name or touch another client's job (verified against a stubbed transport whose fixtures include a foreign client's running and pending jobs). On cancel the command exits 128+signum (130/143) with one plain stderr line; on timeout it keeps the existing plain line and exit 1, now with the stop outcome in that line. A job that finishes normally is unaffected: the wait returns, no stop request is sent, exit 0. The stop is best-effort: a failed stop request does not mask the timeout/cancel itself; a server without the cancel endpoint gets the targeted /interrupt fallback for running jobs and a plain warning for pending ones.

## No-spec Rationale

Not applicable
