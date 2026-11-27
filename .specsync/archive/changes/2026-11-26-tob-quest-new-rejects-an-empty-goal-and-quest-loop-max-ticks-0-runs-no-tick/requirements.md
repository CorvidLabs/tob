---
change: tob-quest-new-rejects-an-empty-goal-and-quest-loop-max-ticks-0-runs-no-tick
artifact: requirements
---

# Requirements

R1 (empty goal): `tob quest new <goal>` SHALL reject an empty goal — a
goal that is empty or whitespace-only — as a plain usage error (non-zero
exit, message naming the problem) and SHALL NOT create any quest record.
Non-empty goals, including ones with surrounding whitespace, are stored
exactly as given (no trimming of stored data).

R2 (zero ticks): `tob quest loop <id> --max-ticks 0` SHALL run zero ticks:
no tick line is printed, the command exits 0 immediately, and the quest's
status is unchanged. `--json` keeps its precedence (it never ticks, before
or after this change).

R3 (negative): `--max-ticks` below 0 SHALL be a plain usage error.

R4 (no change elsewhere): `--max-ticks N` for N ≥ 1 behaves exactly as
before (N ticks, stop on done), including the `--interval` sleep between
ticks.
