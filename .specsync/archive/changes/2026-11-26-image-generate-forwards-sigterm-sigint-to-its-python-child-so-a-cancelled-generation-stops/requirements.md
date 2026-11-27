---
change: image-generate-forwards-sigterm-sigint-to-its-python-child-so-a-cancelled-generation-stops
---

## Requirements

R1 (forwarding): while `tob image generate` (diffusers backend) is waiting
for its Python child, a SIGTERM or SIGINT delivered to the `tob` process
SHALL be forwarded to the child's process, so the child — not the parent —
is what actually stops. The parent adds no other kill; the child's own
signal handling decides how it dies.

R2 (exit mapping): when the child exits because of a forwarded signal, the
command SHALL print one plain stderr line naming the signal and SHALL exit
with 128 plus the signal number (130 for SIGINT, 143 for SIGTERM). Nothing
fails silently (TOB-6); the exit is non-zero (TOB-2).

R3 (old input unchanged): a child that exits on its own keeps today's
behaviour exactly — success: exit 0 and the child's saved-file output;
non-zero: the existing plain line (`image-gen.py exited with status N`)
and the same exit status. The child's stdout/stderr stay inherited
(streaming to the terminal, no pipes).

R4 (testable seam): the spawn-and-forward logic SHALL live in a public
TobKit `Shell` helper that takes an executable and its arguments, so a
test can drive it with a fake child and a real signal (TOB-9). The command
handler itself SHALL additionally be tested the way it is really called:
the built `tob` binary running `image generate` with a fake
`tools/image-gen.py` under `TOB_WORKSPACE`, signalled from outside.
