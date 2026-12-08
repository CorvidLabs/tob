---
spec: dashboard.spec.md
---

# Dashboard — requirements

`Sources/TobKit/Dashboard.swift` — the live one-screen HTML status page. The command
structs (`run`, `open`, `install`, `uninstall`) are in `Sources/tob/Tob.swift`; all data
collection, state, and rendering logic is in `Dashboard.swift`. The page reuses the omlx
module's `OmlxClient` and shells out to local tools (`hc`, `git`, `gh`, `pgrep`).

## Requirements

### REQ-dash-1 — `tob dashboard run` (default)

`tob dashboard` (default subcommand `run`) SHALL keep the page fresh in the foreground.
It rebuilds the whole page every `--interval` seconds (default 60, minimum clamped to 10)
into the data directory (`--data-dir`, default `~/local-ai-bakeoff/dashboard`). Each
rebuild writes `index.html` and `state.json` atomically. Flags: `--once` builds one page
and exits; `--open` opens the page in the default browser after the first build;
`--url` overrides the oMLX base URL.

Acceptance criteria:
- First build prints `Wrote <path to index.html>`; subsequent rebuilds are silent except
  for errors.
- `--once` exits 0 after exactly one build; without it the loop sleeps
  `max(interval, 10)` seconds between rebuilds.
- State (download byte samples, history, GitHub cache) survives rebuilds through
  `state.json`.

### REQ-dash-2 — Page data collection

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
  the team models only (GLM, Qwen, Flint) across the fixed areas (Tool calls, Chough,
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

Download byte samples SHALL be kept in a 15-minute window; the window's oldest sample is
the speed baseline, and a folder that shrinks vs the baseline (a fresh start) resets the
window to the current sample. Speed and ETA SHALL be `(size − baseline) / (now −
baseline.t)` with ETA `max(0, total − size) / speed`; no previous sample, a
non-increasing size, or zero/negative speed yield no speed/ETA. A finished download
(`done`) shows no speed/ETA.

Acceptance criteria:
- Pinned by `testRateWindowKeepsFifteenMinutesAndUsesTheOldestAsBaseline` (bursty growth
  averages out: 4.8 GB over 800 s → 6 MB/s) and `testDownloadRateAndETA`
  (incl. the shrinking-folder case) in `Tests/TobKitTests/DashboardTests.swift`.
- Restarted downloads are judged only on the lines after the last `START` (pinned by
  `testDownloadStatusReadsOnlyTheLastRun`).

### REQ-dash-4 — Rendered page

The rendered `index.html` SHALL be a self-contained single-screen page (inline CSS + SVG,
no external assets) that:

- refreshes itself with `<meta http-equiv=refresh content=60>`;
- shows KPI cards: oMLX up/down + uptime, model memory used/max + models loaded,
  requests in flight + waiting, agents working + terminals open, output tokens today +
  requests, downloads % + GiB, the tracked task (or "add task.json"), and disk free + SSD
  cache;
- draws the team/server node diagram (Leif → Claude → oMLX :8000 → the three team models
  → their agents; downloads; ComfyUI :8188 box);
- shows per-model bar charts (output tokens today, generation tok/s, top 5) and two
  sparklines (model memory, requests in flight) from the trimmed history;
- shows the downloads list with percent bars, the agent-task card (commits, uncommitted
  count, current step), the context-recall table (team models × window sizes, `✓`/`✕`
  with minutes to answer), the scorecard ratings as heat cells, the Now/Next/Done notes,
  and the GitHub card (PRs, CI runs, open issues);
- conveys every status with **icon + label, never color alone**;
- HTML-escapes all dynamic text (`DashboardRenderer.esc`).

Acceptance criteria:
- The page starts `<!doctype html>` and contains the refresh meta tag (pinned by
  `testFullPageRendersFromAnEmptySnapshot`).
- Chips carry text: `chip("failed")` renders `✕ failed`, `chip("working")` renders
  `● working` (pinned by `testRendererPiecesNeverRelyOnColorAlone`).
- No `nan`/`inf` in any rendering path; missing server renders `✕ down`.
- The tab title and favicon encode the overall health: `good`/`warn`/`crit`
  (`DashboardRenderer.health`, `tabTitle`, `favicon`). Satisfies TOB-1.

### REQ-dash-5 — Team model mapping

The team shown SHALL be the three seated models (Leif, 2026-11-21): `GLM-5.3-Flash-oQ4e-mtp`
(seat `orchestrator · 2nd review`), `Qwen3.8-27B-oQ6e-mtp` (seat `checker · reviewer ·
default`), and `flint-oQ4e` (seat `worker`). An `hc` terminal's Pi agent SHALL be mapped
to a team member by terminal name, only when the agent is `pi`: names containing `glm` or
prefixed `orch`/`lead` → GLM; containing `qwen` or prefixed `chk`/`check` → Qwen;
anything else → Flint; non-pi agents get no mapping.

Acceptance criteria:
- Pinned by `testModelKeyFromAgentName` in `Tests/TobKitTests/DashboardTests.swift`
  (`orch-starling-55` → glm, `chk2-starling-55` → qwen, `w-pi-tob` → flint,
  `sh` agent → nil).

### REQ-dash-6 — `tob dashboard open`

`tob dashboard open` SHALL rebuild the page first when `index.html` is missing or older
than 3 minutes, then open it with `/usr/bin/open`. It SHALL print the opened path and,
when the dashboard LaunchAgent is not running, append the hint that the page only
refreshes while `tob dashboard` runs (or after `tob dashboard install`).

Acceptance criteria:
- Fresh page (< 3 min old): no rebuild, just opens.
- Stale or missing page: one rebuild, then opens.
- Hint line appears exactly when `launchctl print gui/<uid>/dev.0xleif.tob.dashboard`
  fails.

### REQ-dash-7 — `tob dashboard install` / `uninstall` (LaunchAgent)

`tob dashboard install` SHALL install a background LaunchAgent that keeps the page
running: it validates that the tob binary (default `~/.local/bin/tob`, `--binary`) is an
executable file, writes `~/Library/LaunchAgents/dev.0xleif.tob.dashboard.plist`
(`RunAtLoad`, `KeepAlive`, `ProcessType: Background`, stdout+stderr →
`~/Library/Logs/tob-dashboard.log`, a fixed `PATH` and `HOME` environment, program
`<binary> dashboard run --data-dir <dir> --interval <max(interval,10)>`), then bootouts
any existing agent and bootstraps the new one into `gui/<uid>`. A missing binary or a
failed bootstrap SHALL throw a `ValidationError` (non-zero exit). `tob dashboard
uninstall` SHALL bootout the agent and remove the plist; the page and its data directory
stay.

Acceptance criteria:
- After `install`, `launchctl print gui/<uid>/dev.0xleif.tob.dashboard` succeeds and the
  log file receives the first `Wrote …` line.
- `install --binary /nonexistent` exits non-zero with `No executable tob at /nonexistent.`
- `uninstall` removes the plist and stops the agent; re-running `open` shows the
  not-running hint. Satisfies TOB-6.

## Constraints

- **Never print a secret (TOB-4).** The page and its state contain no API keys or
  Keychain values; oMLX auth reuses the omlx module's key resolution, and the HTML
  renderer only ever sees the decoded status payloads.
- **Local only (TOB-5).** Data sources are local files, local tools (`hc`, `git`, `gh`,
  `pgrep`, `open`, `launchctl`), and 127.0.0.1 services (oMLX :8000, ComfyUI :8188).
- **Optional everything.** No external source may fail a page build; each degrades to an
  empty or "not running" state.
- **One writer.** The page is written atomically; the LaunchAgent and the foreground
  `run` share the same data directory, so run one or the other (the install flow
  kickstarts/replaces the agent).
- **Pure helpers.** All parsing/rate/trim/parse-table logic lives in pure, exported
  functions so it is unit-testable without a browser or server (TOB-9).

## Out of Scope

- The oMLX HTTP client and its report — omlx module (`Sources/TobKit/Omlx.swift`).
- The `/omlx` Pi overlay — pi module (`pi-extensions/omlx-status.ts`).
- Model downloads themselves (`hf download`) — the dashboard only observes their logs,
  folders, and processes.
- Any write to the oMLX server, GitHub, or Pi sessions: the dashboard only reads
  (`gh`/`git`/`hc` invocations are all read-only).

### REQ-dashboard-1

The team shown SHALL be (this requirement supersedes the legacy REQ-dash-5, renumbered to the module-prefix convention) the three seated models (Leif, seats set 2026-12-06,
amended 2026-12-07): `GLM-5.3-Flash-oQ4e-mtp` (seat `orchestrator · 2nd
review`), `Qwen4-35B-A3B-oQ6e-mtp` (seats `general agent · reviewer · checker ·
default`), and `Ternary-Bonsai-2.5-27B-mlx-2bit` (seat `worker`; the full id —
the short name 404s). An `hc` terminal's Pi agent SHALL be mapped to a team
member by terminal name, only when the agent is `pi`: names containing `glm` or
prefixed `orch`/`lead` → GLM; containing `qwen` or prefixed `chk`/`check` →
Qwen; containing `bonsai` or `ternary` → Ternary-Bonsai; anything else → the
general seat (Qwen4) so an unmatched name degrades to a seated member, never a
retired key; non-pi agents get no mapping.

**Acceptance Criteria:**

1. `dashboardTeam` lists the three current models with the seats above and no
   retired member (Flint, Qwen3.8, Inkling, DeepSeek) as current.
2. Pinned by `testModelKeyFromAgentName` in
   `Tests/TobKitTests/DashboardTests.swift` (`orch-starling-55` → glm,
   `chk2-starling-55` → qwen, `w-pi-bonsai` → bonsai, `w-pi-tob` → qwen,
   `sh` agent → nil).
3. The rendered name map covers the three served ids.

