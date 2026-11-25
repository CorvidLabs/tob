# Changelog — quest new rejects an empty goal; loop --max-ticks 0 runs no tick

- **Fixed**: `tob quest new ""` (and a whitespace-only goal) is now a plain
  usage error (`quest new: a goal is required (got an empty goal)`,
  non-zero exit) that creates no quest record; pre-fix it created a
  goal-less quest (quest q-6-4, REQ-core-18).
- **Fixed**: `tob quest loop <id> --max-ticks 0` now runs zero ticks —
  nothing printed, exit 0, quest status unchanged; pre-fix one tick line
  was printed. `--max-ticks -1` is now a plain usage error; pre-fix it
  ran one tick and stopped.
- `--max-ticks 1` and higher are unchanged: one tick line per tick, pinned
  by `testQuestLoopMaxTicksOneStillPrintsOneTick`.

