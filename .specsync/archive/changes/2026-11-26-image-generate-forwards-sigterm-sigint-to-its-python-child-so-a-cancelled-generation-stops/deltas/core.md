# Delta — core

Quest q-3 ("Cancelling an image stops the work"), subquest q-3-1: the
diffusers backend of `tob image generate` spawns the Python child with a
bare `Process` and no signal handling, so a SIGTERM/SIGINT that reaches
the `tob` process kills the parent and orphans the child, which keeps
generating on the GPU. This change forwards the signal to the child and
maps the exit.

## Added

### REQUIREMENT REQ-core-26

`tob image generate` (diffusers backend) SHALL forward SIGTERM and SIGINT
to the Python child it spawns while the child is running, so a cancel that
reaches the command stops the generation. A SIGTERM or SIGINT delivered to
the command while the child runs SHALL be delivered to the child's process,
and the command SHALL then exit with 128 plus the signal number (130 for
SIGINT, 143 for SIGTERM) after printing one plain stderr line naming the
signal. A child that exits on its own SHALL keep the existing behaviour:
exit 0 on success, and for a non-zero child exit the existing plain line
and the child's own status. The child's stdout and stderr SHALL remain
inherited by the child (streaming unchanged). Satisfies TOB-2, TOB-6 and
TOB-9.

Acceptance Criteria:
- A unit test drives the spawn-and-forward helper with a fake child (a
  shell script that traps the signal, records it, and exits 128+signum) and
  a real signal to the command process; the child's record shows it
  received the signal and the exit code is 143 (SIGTERM) or 130 (SIGINT).
- A real-path test runs the built `tob image generate` with a fake
  `image-gen` script under `TOB_WORKSPACE`, sends SIGTERM and SIGINT from
  outside, and asserts the child observed the signal and the exit codes
  143 / 130.
- Old input: a child that exits on its own (0 and non-zero) keeps today's
  exit behaviour.
