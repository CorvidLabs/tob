# Delta — image

Quest q-3, subquest q-3-2: the ComfyUI client gains a prompt-scoped stop.
The command-level behaviour (exit codes, plain lines, signal adoption) is
in the core delta (REQ-core-27/28); this delta pins the client contract
that keeps the stop from ever touching another client's job.

## Added

### REQUIREMENT REQ-image-10

`ComfyUIClient` SHALL provide `stopPrompt(promptId:clientId:)`, which
stops the named job and nothing else. The stop SHALL be addressed strictly
to the given prompt_id: primary path `POST /api/jobs/{prompt_id}/cancel`
(state-agnostic, idempotent — running jobs interrupted and pending jobs
dequeued by prompt_id match on the server, finished or unknown ids a
no-op, replying `{"cancelled": bool}`). When that endpoint answers
HTTP 404 (a server without it), the client SHALL fall back to a `GET
/queue` snapshot and, when the prompt is the running one, a targeted
`POST /interrupt` whose body carries the prompt_id; when the prompt is
only pending the client SHALL send no delete and report the job as
left-pending with a plain notice. The client SHALL NOT send an
`/interrupt` without a prompt_id (the global form) and SHALL NOT delete
queue entries by index, so no request in the stop path can name or remove
another client's job. The stop SHALL return a report (cancelled flag plus
a human-readable note); transport failures (unreachable, non-2xx other
than the 404 fallback trigger) SHALL throw, and callers SHALL treat the
stop as best-effort, folding the failure into their own plain line
instead of letting it mask the timeout or cancellation.

`waitForPrompt` SHALL take the client id and an optional stop predicate:
on the predicate flipping, it SHALL attempt the stop for its own
prompt_id and throw a `cancelled` error; on exhausting the timeout budget
it SHALL attempt the stop and throw `timedOut` as before; when the job
composes normally it SHALL send no stop request. Existing error kinds
(`unreachable`, `httpError`, `timedOut`) SHALL keep their current
meanings. Satisfies TOB-6 and TOB-9.

Acceptance Criteria:
- Stubbed-transport tests (fixtures include a foreign client's running
  and pending jobs) assert: the primary path sends exactly
  `POST /api/jobs/<own-id>/cancel`; the 404 fallback sends
  `POST /interrupt` with the own prompt_id in the body for a running job
  and nothing for a pending job; no request path or body ever names a
  foreign prompt_id.
- `waitForPrompt` timeout and stop-predicate cases send the stop request
  before throwing; the normal-completion case sends none.
- Old input: the existing wait-error-kind tests pass unchanged.
