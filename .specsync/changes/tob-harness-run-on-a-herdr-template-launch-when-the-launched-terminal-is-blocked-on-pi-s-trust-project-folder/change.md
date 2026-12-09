---
id: tob-harness-run-on-a-herdr-template-launch-when-the-launched-terminal-is-blocked-on-pi-s-trust-project-folder
state: verifying
type: operations
base_commit: 2cafe1bf7e8f7f62b730728bee1706a567bca0e5
---

# Tob harness run on a herdr template launch: when the launched terminal is blocked on pi's Trust-project-folder permission dialog the run must fail fast with an honest message naming the cwd (instead of leaving the seat blocked with the task undelivered), and the task must be delivered as the first user message once the dialog is answered — live-found on the bench-kit worker dispatch (t1r9, Qwen3-Coder-Next-80B): the worker answered the trust dialog itself and never received the task

## Intent

tob harness run on a herdr template launch: when the launched terminal is blocked on pi's Trust-project-folder permission dialog the run must fail fast with an honest message naming the cwd (instead of leaving the seat blocked with the task undelivered), and the task must be delivered as the first user message once the dialog is answered — live-found on the bench-kit worker dispatch (t1r9, Qwen3-Coder-Next-80B): the worker answered the trust dialog itself and never received the task

## Affected Canonical Specs

- `core`

## Acceptance Criteria

- 1) When a herdr template launch's terminal is blocked on the trust dialog, tob harness run exits non-zero fast (within the wait budget) with a message naming the seat, the session id and the cwd to trust — the seat is not left silently blocked with the task undelivered. 2) The task text is delivered to the worker as its first user turn after the dialog is answered (pinned by a fake-client test asserting body/task ordering on the herdr path). 3) No change to the rune path or to hc itself. 4) Full swift test suite green; lint clean; real tob.toml md5 unchanged.

## No-spec Rationale

Not applicable
