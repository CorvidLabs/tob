## Modified

### REQUIREMENT REQ-daemon-4

`tob daemon --once` SHALL evaluate due jobs once and exit. `tob daemon
status` SHALL print the configured jobs and each job's last run result from
the daemon state file, without starting anything. The status table's JOB,
SEAT, SCHEDULE, LAST RUN and OUTCOME columns SHALL stay separated when a value
overflows its column width: a long job name never runs into the seat, and a
`running since …` cell never glues onto its outcome (dogfood q-21-4,
2026-12-14: a long job name ran into the seat and the word running stuck to
the timestamp).

Acceptance Criteria:

- `--once` evaluates and exits without looping; `status` prints the job table
  and last results with nothing spawned.
- A job name longer than its column and a running marker keep every column
  separated; a table whose values all fit their columns renders exactly as
  before (test).

#### Source

Quest q-21-4 (tob 0.6.0 scratch-HOME dogfood, 2026-12-14). Criterion TOB-1
(hi/tob.md): output readable at a glance.
