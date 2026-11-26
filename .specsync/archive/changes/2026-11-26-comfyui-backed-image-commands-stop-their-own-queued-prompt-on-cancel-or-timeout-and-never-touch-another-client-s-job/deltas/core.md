# Delta — core

Quest q-3 ("Cancelling an image stops the work"), subquest q-3-2. The
ComfyUI-backed image commands (`image generate --backend comfyui`,
`image 3d` — command code in `Sources/tob/Tob.swift` and
`Sources/tob/Image3D.swift`, owned by this spec) today leave their
ComfyUI job running when the wait times out or the command is signalled.
This change stops the command's own job, addressed strictly by its
prompt_id, so another client's job is never touched. The ComfyUI client
methods themselves are specified in the image module (REQ-image-10 of
the image delta).

## Added

### REQUIREMENT REQ-core-27

The shared kit SHALL provide a signal-watch primitive (`SignalWatch`)
that arms SIGTERM and SIGINT handlers recording the first received
signal, and forwards it to a registered child process pid while armed.
The handler SHALL be async-signal-safe (record the signum and signal the
registered pid; nothing else), the recorded signum SHALL be readable from
any thread, a later signal SHALL NOT overwrite the first, and disarming
SHALL restore the previous signal dispositions. The 128-plus-signum exit
convention (130 for SIGINT, 143 for SIGTERM) established for a
signalled command SHALL be used by every command that adopts the
primitive. Satisfies TOB-2 and TOB-6.

Acceptance Criteria:
- A unit test arms the watch, sends a real SIGTERM to the test process,
  and reads signum 15; a follow-up SIGINT does not overwrite it; disarming
  restores the default dispositions.

### REQUIREMENT REQ-core-28

The ComfyUI-backed image commands (`image generate --backend comfyui` and
`image 3d`) SHALL stop the ComfyUI job they queued when their wait ends in
a timeout or the command is cancelled by SIGTERM or SIGINT, using the
stop methods of REQ-image-10 addressed to their own prompt_id. On a
cancelled wait the command SHALL print one plain stderr line naming the
signal and the stop outcome and SHALL exit with 128 plus the signal
number (130 for SIGINT, 143 for SIGTERM). On a timeout the command SHALL
keep its existing plain line and exit 1, with the stop outcome folded
into that line. A stop that fails to reach the server SHALL NOT mask the
timeout or cancellation: the line SHALL say the job may still be running
and how to cancel it in ComfyUI. `image 3d`'s restyle subprocess SHALL
receive the forwarded signal while it runs, and the command SHALL
propagate the child's 128-plus-signum exit. A job that finishes normally
SHALL be unaffected. Satisfies TOB-2, TOB-6 and TOB-9.

Acceptance Criteria:
- Stubbed-transport tests assert the stop requests name only the command's
  own prompt_id (fixtures include a foreign client's running and pending
  jobs).
- `waitForPrompt` sends the stop before throwing on timeout, and on a
  `shouldStop` flip throws the cancelled error after the stop attempt; the
  normal-completion path sends no stop request.
- Live acceptance (recorded at ship time): with a foreign job queued on
  the real ComfyUI, a SIGTERM or `--timeout` stops only the command's own
  job; the foreign job completes.
