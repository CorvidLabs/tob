# Delta — pi

Quest q-3 ("Cancelling an image stops the work"), subquest q-3-3. Today
`/image`'s runner (`streamCommand` in `pi-extensions/tob.ts`) signals only
the direct child of `tob image generate` on Esc and on timeout, so
descendants of the generation — the Python diffusers child, `image 3d`'s
restyle subprocess — keep running after the cancel. This change makes the
extension kill the whole spawned process group.

## Added

### REQUIREMENT REQ-pi-8

The `/image` command SHALL run the spawned generation command as the
leader of its own process group on POSIX platforms, and SHALL signal
SIGTERM to that whole process group — not only the direct child — when
the user cancels (Esc/abort) or when the command's timeout fires, so that
every descendant of the generation stops with the cancel. When the group
no longer exists (the command already exited) or the platform cannot
signal a process group, the kill SHALL fall back to signalling the direct
child and SHALL NOT throw out of the kill path. On non-POSIX platforms
the spawn SHALL stay plain and the direct-child kill SHALL be used. The
rest of the `/image` contract of REQ-pi-4 (argument parsing, model
picker, the 20-minute timeout, the saved-line open, the "Image cancelled"
notification, exit-code reporting with 124 on timeout) SHALL be
unchanged: a command that exits on its own still resolves with its own
code and `killed` false, and no signal SHALL be sent on the normal path.
Satisfies TOB-3 and TOB-9.

Acceptance Criteria:
- The extension test drives the real runner with a fake command whose own
  child keeps running: on abort and separately on a short timeout, both
  the direct child and its grandchild are dead (no signal survives to
  them), and the result carries the killed flag (124 on timeout).
- A normal-exit fake command resolves with its code and `killed` false,
  and an abort fired after the exit throws nothing out of the kill path.
- Pinned in `pi-extensions/tob.test.ts` (run by `fledge run test-pi`).
