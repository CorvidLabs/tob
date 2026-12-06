## Modified

### REQUIREMENT REQ-dashboard-2

One rebuild SHALL collect, in a single `DashboardCollector.collect` pass:

- **oMLX** — server status, today's per-model usage, and SSD cache via `OmlxClient`
  (omlx module).
- **Agents** — `hc ls` parsed as JSON; only terminals whose state is `working`, `idle`,
  or `blocked` are shown; home directory is abbreviated to `~` in `cwd`.
- **Downloads** — from `downloads.json` in the data dir (label, repo, total bytes):
  current size from the `~/.omlx/models/<dir>` folder, state from the
  `~/.omlx/download-<dir>.log` lines after the last `START` marker
  (`DONE_<dir>` → done, `FAILED` → failed, else `downloading` if `pgrep -fl "bin/hf download"`
  shows the repo, else `stopped`), and speed/ETA from byte samples.
- **Agent task** — from `task.json` in the data dir (title, issue, clone, base, agent,
  files): commits after `base` via `git -C <clone> log --oneline <base>..HEAD`, uncommitted
  file count via `git status --porcelain`, the files listing for the named folder, and the
  latest Pi session transcript (`~/.pi/agent/sessions/<--cwd-encoded-->/*.jsonl`) for
  step count and the recent step. Missing `task.json` hides the task card.
- **Recall** — `~/local-ai-bakeoff/context-tests-2026-11-21/recall.jsonl`, first
  (uncached) result per model+size.
- **Ratings** — `~/local-ai-bakeoff/onboarding-2026-11-21/SCORECARD.md`, table rows for
  the team models only (GLM, Qwen, DeepSeek) across the fixed areas (Tool calls, Chough,
  SpecSync, Code, Swift, Review accuracy, Writing accuracy).
- **Notes** — `notes.json` in the data dir (`now`, `next`, `done` lists).
- **GitHub** — for `0xLeif/tob`: open PRs (`gh pr list`), the two most recent workflow
  runs (`gh run list -L 2`), and the open-issue count (`gh issue list`); cached in state
  for 240 s so the 60-s rebuild does not re-query GitHub every minute.
- **ComfyUI** — up/down from `http://127.0.0.1:8188/system_stats` (3-s timeout).
- **Disk** — free space on the home volume.
- **History** — one point per rebuild (memory GiB, active requests), trimmed to the last
  3 hours and at most 180 points.

Acceptance criteria:
- Every source is optional: a missing file, tool, or service yields an empty section,
  never a failed build (each read is a `try?`/`?? []` guard).
- The page builds and renders correctly with an empty snapshot (pinned by
  `testFullPageRendersFromAnEmptySnapshot`).

### REQ-dash-3 — Download speed and state logic

Acceptance Criteria:
- Every source is optional: a missing file, tool, or service yields an empty section,
  never a failed build (each read is a `try?`/`?? []` guard).
- The page builds and renders correctly with an empty snapshot (pinned by
  `testFullPageRendersFromAnEmptySnapshot`).

## Removed

### REQUIREMENT REQ-dash-2

Superseded by `REQ-dashboard-2` (renamed to the module-prefixed ID) in this
change; the same collection SHALLs live on there with the DeepSeek team
filter.
