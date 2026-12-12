---
change: the-dashboard-renders-a-throughput-card-a-per-day-trend-graph-of-total-completion-tokens-and-weighted-generation-tok-s
artifact: context
---

# Context

Quest q-13-2 (q17). `tob omlx usage` (REQ-omlx-10, PR #130, `main@d215c2f5`)
writes one JSON row per (day, model) to `daily.jsonl` under the tob data
directory, `$TOB_USAGE` overriding the directory. The live file already holds
three rows for one day (the three seated models). Nothing reads that history
back: the dashboard's throughput picture is "today" only, because it reads the
oMLX server's live usage report at collect time.

**The dispatch's premise was wrong, and this is the first thing a reader needs
to know.** The dispatch described the dashboard as "plain HTML/JS reading
state.json" in a separate bakeoff folder, with "tob-side change NOT in scope".
Measured on this machine before any edit:

- The bakeoff folder is **not a git repository** and has **no `.chough/` and no
  `.specsync/`**. It holds four data files (`downloads.json`, `notes.json`,
  `task.json`) and two **generated** files.
- `index.html` is 52 KB of server-rendered HTML with **no `<script>` at all**;
  `state.json` holds only collector carry-over (`downloadWindows`, `history`,
  `github`, `downloads`) — it is not the page's data source.
- Both are written by `tob dashboard run` (`Sources/TobKit/Dashboard.swift`,
  `DashboardRenderer.html`), which rebuilds the whole page every interval into
  that folder (REQ-dash-1).

So the throughput card cannot be added "in the dashboard repo": the renderer is
tob's Swift code, the dashboard requirements live in this checkout at
`specs/dashboard/requirements.md`, and the change is a tob-side change in the
`dashboard` module. That is the branch the dispatch's own decision tree names
("record the change in the tob checkout's specsync … if that is where dashboard
requirements live"), so it is the branch taken here. The consequence for the
human: this change edits `Sources/TobKit/Dashboard.swift`, so `swift test` and
`python3 tools/lint_limits.py` are its gates, not "checks that may not exist".

What a session picking this up mid-flight needs:

- The row type and the tolerant read already exist: `OmlxUsageRow` (the nine
  pinned keys) and `OmlxUsageHistory.read(at:)` / `.fileURL(env:home:)` in
  `Sources/TobKit/OmlxUsageHistory.swift`. No second JSONL reader.
- The page's chart vocabulary is `DashboardRenderer.barChart` and
  `sparkline`; `sparkline` is intra-day (its axis labels are `HH:mm` and "last
  N min"), so a day-granularity series needs its own small renderer rather than
  a reuse.
- `Sources/TobKit/Dashboard.swift` is 781 lines and the lint ceiling is 800 per
  file (`tools/lint_limits.py`), so the aggregation, the day renderer and the
  card markup go in a new file, and `Dashboard.swift` gains only the snapshot
  field, the collect line and the card call.
- No prior attempt was ruled out: the checkpoint held no decisions, criteria or
  bugs when this session started, and the session's own history is one `start`
  line.
