# Delta — daemon

## Modified

### REQUIREMENT REQ-daemon-1

`tob daemon` SHALL run in the foreground as a resident process: it loads job
definitions from `[daemon]`/`[[daemon.jobs]]` in the tob config, ticks every
30 seconds, and for each due job SHALL spawn the job's bound seat through the
harness trait with the job's task text and cwd, wait for the run to finish,
and append one log line (UTC timestamp, job name, outcome) to the daemon log.
The daemon SHALL also own the live rune sessions the party conductor starts:
it holds the RuneHarness and the rune PTY children, and a later tob command
SHALL read (bounded transcript) or stop (kill) a conductor-started rune
session by asking the daemon; the harness session-store file remains the
outcome record, not the living session.

Acceptance Criteria:
- With a stub harness and a temp config, one due job spawns the seat once with the job's task and cwd, waits, and appends exactly one log line naming job and outcome.
- A rune session started by the conductor survives the requesting tob process; a later tob process reads its transcript and stops it through the daemon (tested where the machine allows, else recorded as live evidence with the exact commands).
- When the daemon is absent, a read or stop of a rune session fails with a plain message naming the daemon and the fix, never a hang.
