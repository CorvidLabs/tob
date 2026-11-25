---
change: comfyui-backed-image-commands-stop-their-own-queued-prompt-on-cancel-or-timeout-and-never-touch-another-client-s-job
---

## Requirements

R1 (scoped stop): `ComfyUIClient` gains `stopPrompt(promptId:clientId:)`
which stops the named job and nothing else. Primary path: `POST
/api/jobs/{prompt_id}/cancel` (ComfyUI v0.46 upstream; state-agnostic,
idempotent, matched by prompt_id). When that endpoint is unavailable
(HTTP 404), fall back to `POST /interrupt` with `{"prompt_id": …}` when the
job is the running one (checked against a `GET /queue` snapshot), and
report a pending job as left-pending with a plain warning — never a
global `/interrupt` (no prompt_id) and never an index-based whole-queue or
blind-index delete, because either could land on another client's job.

R2 (timeout stops the job): `waitForPrompt` attempts `stopPrompt` for its
own prompt_id before throwing `.timedOut`, and the commands keep their
existing timeout line and exit 1, with the stop outcome folded into that
one plain line (stopped / stop failed / server unreachable). The stop is
best-effort: a failed stop never masks the timeout or the job's own
failure.

R3 (cancel stops the job): while waiting, SIGTERM/SIGINT to the command
are observed (via the signal-watch primitive from the q-3-1 change) and
abort the wait: `stopPrompt` for the own prompt_id, then one plain stderr
line naming the signal and the stop outcome, and exit 128 + signum (130
SIGINT, 143 SIGTERM). `waitForPrompt` gains an optional
`shouldStop: (() -> Bool)?` and throws a new `.cancelled(promptId)` case.
`image 3d`'s restyle subprocess (a `tob image generate` child) receives
forwarded signals while it runs, and the parent propagates the child's
128+signum exit.

R4 (another client's job is never touched): every request the stop path
sends is addressed to the command's own prompt_id (in the URL or the
`prompt_id` body field). Tests assert this against a stubbed transport
whose fixtures include a foreign client's running and pending jobs: only
the expected own-id requests are made.

R5 (old input unchanged): a job that finishes normally returns from the
wait exactly as today — no stop request is sent, no new output, exit 0 —
and the existing error kinds (`.unreachable`, `.httpError`, `.timedOut`)
keep their meanings for the cases that do not involve a stop.
