---
change: pi-image-cancels-the-whole-spawned-process-group-on-esc-and-on-timeout-so-every-descendant-of-the-generation-stops
---

## Requirements

R1 (group spawn + group kill): `streamCommand` spawns the command with
`detached: true` on POSIX platforms, so the child leads its own process
group; the timeout and the Esc/abort paths both signal SIGTERM to the
whole group (`process.kill(-child.pid, "SIGTERM")`), not just the direct
child. Every descendant of the spawned command — the Python generation
child, any nested helper subprocess — stops.

R2 (robustness): if the group is already gone (`ESRCH`) or the platform
cannot signal a process group, the kill falls back to signalling the
single child (`child.kill`) and never throws out of the kill path; on
non-POSIX platforms the spawn stays plain and the single-child kill is
used (today's behaviour).

R3 (old input unchanged): a command that exits on its own keeps
`streamCommand`'s contract exactly — code from `close`, `killed` only
true when the abort/timeout path fired, stdout/stderr line streaming and
the `imageStatusLine` handling untouched. The `/image` UI contract
(REQ-pi-4: "Image cancelled" notify, 124 on timeout, saved-line open) is
unchanged.

R4 (testable, real path): `streamCommand` is exported for the extension
test. The test (node:test, `fledge run test-pi`) drives the real
`streamCommand` with a fake command script whose own child keeps running,
fires abort and separately the timeout, and asserts both the direct child
and the grandchild are dead (poll `process.kill(pid, 0)` → ESRCH), plus a
normal-exit case that shows no signal was sent. No mock servers, no
harnesses — a temp script and real process groups.
