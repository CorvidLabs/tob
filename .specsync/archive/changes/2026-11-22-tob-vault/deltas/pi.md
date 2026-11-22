# Delta — pi

`tob notes` is retired into `tob vault` (Leif's recorded decision, session ship-010).
The `/tob` picker and Tab completions derive from `tob --experimental-dump-help`, so
they adapt to the new subcommand set automatically (REQ-pi-2/REQ-pi-3 need no change);
the retirement touches only REQ-pi-1's failing-command example and the extension's
static description string, which this delta updates.

## Modified

### REQUIREMENT REQ-pi-1

`/tob <args>` SHALL run the `tob` binary with the given arguments and report the result
in the Pi chat: on success it notifies stdout (trimmed; `(no output)` when empty); on
failure it notifies stderr (falling back to stdout) plus `[exit N]`, as an error. The
argument string is split into argv tokens with a quote-aware splitter (double and single
quotes group words; whitespace splits; `--` is forwarded through). Execution has a
10-minute timeout and a working indicator while running. The command's static
description SHALL list the current top-level subcommands (with `vault`, without
`notes`).

Acceptance Criteria:
- `/tob env` produces the same text as `tob env` in a terminal.
- `/tob omlx status --range 7d` forwards the flags intact.
- A failing command (e.g. `/tob vault bogus`) shows the error plus the exit code.
- Satisfies TOB-3.