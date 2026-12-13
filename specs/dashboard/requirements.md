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
- draws the team/server node diagram (Leif → the team roster's orchestrator member as
  the coordinator node → oMLX :8000 → the three team models → their agents; downloads;
  ComfyUI :8188 box);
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

**The dashboard roster SHALL render from the config-file team roster (the
core module's team.toml), not from a hardcoded constant.** The scorecard
filter and name map SHALL derive from the loaded roster's keys and served
ids; a row naming an unserved model SHALL be marked unseated in the render.
An `hc` terminal's Pi agent SHALL still be mapped to a team member by
terminal name, only when the agent is `pi`: names containing `glm` or
prefixed `orch`/`lead` map to the GLM member's key; containing `qwen` or
prefixed `chk` or `check` map to the Qwen member's key; containing `bonsai` or
`ternary` map to the Ternary-Bonsai member's key; anything else maps to the
default/general member's key (a seated member, never a retired key); non-pi
agents get no mapping. The mapping vocabulary is the shipped default
roster's keys (`glm`, `qwen`, `bonsai`); a roster with other keys still
renders its rows, and its agents group only under this default vocabulary.

**Acceptance Criteria:**

1. DashboardTests pin the render against a fixture roster file (not the
   constant), including the unseated-marking path.
2. The team-constant test becomes a default-constant test (shipped default
   equals the served team).
3. `testModelKeyFromAgentName` pins the mapping: `orch-starling-55` to
   glm, `chk2-starling-55` to qwen, `w-pi-bonsai` to bonsai, `w-pi-tob` to
   qwen, `sh` agent to nil.

### REQ-dashboard-2

**The dashboard SHALL render a "Daemon runs" card from the daemon's bounded run
history** (the `DaemonState.history` PR #120 added): one row per run with the job
name (HTML-escaped), the outcome as a chip (icon + label, never color alone — an
`error` run is a crit `✕ error` chip, an `interrupted` run a warn `▲ interrupted`
chip, never a muted circle), and the run's real finish time in local time,
newest first. The card shows at most the 8 newest runs and is absent when the
daemon has no history. The collector reads `daemon-state.json` leniently: a
missing or pre-history state file is no runs, never an error. (Known limit: the
collector reads the default state directory; a configured `[daemon]
state_directory` is not consulted — record it in the spec, not silently.)

Acceptance Criteria:
- A snapshot with runs renders the "Daemon runs" card; job, outcome chip, real
  finish time; newest first (pinned by position in the rendered HTML).
- No runs renders no card; job names are escaped.
- The collector reads a pre-history state file AND a missing file as no runs.
- `chip("error")` is `✕ error` (crit) and `chip("interrupted")` is
  `▲ interrupted` (warn), pinned beside `testRendererPiecesNeverRelyOnColorAlone`.

### REQ-dashboard-3

The team/server node diagram's coordinator node between Leif and oMLX :8000
SHALL render the team roster's orchestrator member — its label as the node
title, its ROLE as the visible subtitle (never a doubled seat line — the
seat lives in the member row and the hover tooltip) —
and SHALL NEVER hard-code a model name for that node (Leif, 2026-12-10: GLM
orchestrates; no Herdr template runs Claude). All other REQ-dash-4 diagram
requirements are unchanged. Satisfies the dashboard roster-render rule.

Acceptance Criteria:
- The shipped-default diagram carries the orchestrator member's label and role in the
  coordinator node, and never `>Claude<`.
- The page still starts `<!doctype html>` with the refresh meta (existing pins hold).

### REQ-dashboard-4

**The dashboard SHALL render a "Throughput" card from the daily usage history
(`tob omlx usage`, REQ-omlx-10): one point per recorded day, carrying the day's
total completion tokens and the day's weighted average generation speed.** This
requirement extends the page's collected sources (REQ-dash-2) and the page's
card list (REQ-dash-4); it changes no clause of either.

**Collection.** The collect pass SHALL read the usage history file
`daily.jsonl` under the tob data directory — the file `tob omlx usage` writes,
with `$TOB_USAGE` overriding the directory the same way it overrides the
recorder's — through the recorder's own tolerant read
(`OmlxUsageHistory.read(at:)`, which counts unreadable lines instead of dropping
them), and SHALL collapse the rows into one point per recorded day. The read
happens in the same collect pass and adds no network call. A missing file, an
empty file, or a file with no readable row SHALL be no days: never an error,
never a failed build, and never an invented number (REQ-dash-2's
optional-everything rule).

**The day's numbers.** A day's total completion tokens SHALL be the sum of that
day's rows' `completion_tokens`. The day's weighted average generation speed
SHALL be that day's summed `completion_tokens` divided by that day's summed
`generation_seconds`, over every recorded model of that day — never the mean of
the models' own `generation_tps` values, which would weight a 20-second intern
row the same as a 70-minute orchestrator row. A day whose generation seconds sum
to zero SHALL render `0` tok/s, never `nan` or `inf` (REQ-dash-4). Every
recorded model on the machine SHALL count toward the day; the card is the
machine's throughput, not the roster's, and a row whose model is not seated
SHALL still count.

**The card.** The card SHALL show the newest 14 recorded days, oldest dropped
and oldest first, with each day's short date label, both series' numbers as
text, and a hover title per point carrying the full date, both numbers and the
number of models that made the day. A single recorded day SHALL render as the
card's last-value line rather than a graph. With no recorded day the card SHALL
be absent from the page — not empty, and not an error. The card SHALL add no new
page asset or script: it reuses the page's existing inline CSS and SVG
vocabulary, states its weighting rule in a caption, and conveys nothing by color
alone (REQ-dash-4).

Acceptance Criteria:
- Two days of rows render two points, oldest first, and the token point equals that day's summed `completion_tokens` across its models.
- The speed point equals summed `completion_tokens` / summed `generation_seconds` for the day, pinned against a fixture where the mean of the models' `generation_tps` would give a different number.
- A day whose generation seconds sum to 0 renders `0` tok/s, and no rendered page contains `nan` or `inf`.
- More days than the window renders only the newest 14, oldest dropped.
- A missing file, an empty file and a file of unreadable lines each yield no card and a page that still renders from `<!doctype html>`; the collector's lenient read is pinned directly, not only through the pure helper.
- A row whose model is not on the roster still counts toward its day.
- The empty-snapshot pin (`testFullPageRendersFromAnEmptySnapshot`) passes unchanged, and a page built from a snapshot that carries days contains the throughput card.

### REQ-dashboard-5

**The dashboard SHALL render a "Party" card from the seated roster and the daily
usage history (`tob omlx usage`, REQ-omlx-10): one row per seated character
carrying that character's name, level and XP toward the next level, and one line
per model carrying that model's generation tok/s on the newest recorded day.**
This requirement extends the page's collected sources (REQ-dash-2) and the
page's card list (REQ-dash-4); it changes no clause of either.

**Collection.** The collect pass SHALL read the seated roster through the same
reader `tob agent status` uses (`SeatsConfig.seats`, `TOB_SEATS` overriding the
config file), and SHALL compute each seated character's level and XP through the
same `CharacterCompute.state` call the panel makes, over the same sources: the
character's scorecard rows (`<workspace>/docs/evidence/<seat>-scores.jsonl`,
plus the files the operator's `[names]` map resolves to that seat, read through
`XpSourcesConfig.resolveName` and never rewritten), the evidence ledger's award
events, and the operator's `xp.toml` weights. The card SHALL NOT re-derive the
level curve, the award values or the weights: a second implementation of any of
them is a defect, however close it reads. Every source is optional (REQ-dash-2):
a scorecard file that cannot be read contributes no rows for that seat, and a
ledger that cannot be read contributes no ledger awards and is reported as
unreadable rather than silently paid as zero. An `xp.toml` that cannot be read
SHALL yield no card rather than a card computed with weights the operator did
not choose. The read happens in the same collect pass and adds no network call.

**The card's numbers.** A character's level and XP SHALL be the values
`CharacterCompute.state` returns for that character over those sources, and the
XP progress SHALL be printed as the total against the XP the next level needs.
A model's generation tok/s on the newest recorded day SHALL be that day's summed
`completion_tokens` for that model divided by that day's summed
`generation_seconds` — the rule REQ-dashboard-4 states for a day, applied to one
model, and never the mean of the recorded `generation_tps` values. A model with
no generation seconds SHALL render `0` tok/s, never `nan` or `inf`. A seated
character whose model has no row on the newest recorded day SHALL render an
honest `0` rather than dropping out of the card or borrowing an older day's
rate. A seat whose model is not an oMLX model id joins nothing and reads `0`.

**The card.** The card SHALL render after the Throughput card, in the page's
first row, and SHALL show one row per seated character with the character's
name, a level badge and the XP total against the next level, then one line per
model recorded on the newest day with that model's token count and tok/s. The
day SHALL be named on the card in the page's short `MM-dd` form, with the full
date and the row counts in hover titles. Every number SHALL be text; nothing
SHALL be conveyed by color alone; every dynamic string SHALL go through the
page's escaper. The card SHALL add no new page asset and no script: it reuses
the page's existing inline CSS vocabulary, and the first row's grid tracks SHALL
be requested with a class and never with an inline `grid-template-columns`, so
the `@media (max-width:900px)` stacking rule keeps winning on a narrow window.

**Absence.** With no seated character, or with a usage history that is missing,
empty or holds no readable row, the card SHALL be absent from the page — not
empty, and never an error; the page SHALL still build from `<!doctype html>`.

Acceptance Criteria:
- With a seats roster and a usage history present, the rendered page carries one Party card after the Throughput card, with one row per seated character.
- Each row's level, XP total and next-level XP equal `CharacterCompute.state` over the same fixtures, and the level equals `CharacterMath.level(forXp:base:)` for that XP.
- A scorecard award and a ledger award each reach the card's XP through the panel's own math; an unreadable ledger is reported unreadable instead of being paid as zero.
- Each model line carries that model's tok/s on the newest recorded day, pinned against a fixture where the mean of the recorded `generation_tps` values gives a different number.
- A model with zero generation seconds, and a seated model with no row on the newest day, each render `0`; no rendered page contains `nan` or `inf`.
- An empty seats roster and a missing, empty or unreadable usage history each render no card, and the page still renders from `<!doctype html>`.
- The rendered page carries no inline `grid-template-columns`, the stylesheet carries the five-track rule, and the `@media (max-width:900px)` block stacks the five-track row.
- The empty-snapshot pin passes unchanged. The one pre-existing pin that changes is the throughput card's media-rule assertion, which now names `.r1.r5` beside `.r1.r4` because the stylesheet's stacking rule gained the new selector; no other pre-existing pin or card is touched.

### REQ-dashboard-6

**The dashboard SHALL render a "Quests" card from the same quest ledger `tob
quest list` reads, through the shared board renderer's vocabulary (core module's
REQ-core-board-1/4): one row per quest and subquest carrying the shared
BoardStatus glyph AND the quest's text label — done ✅, active 🟢, waiting ⬜,
blocked ⛔ — with the tree structure preserved and every dynamic string
HTML-escaped through the page's `esc` seam.** The card SHALL be absent when the
ledger holds no quests or cannot be read, never an empty shell and never a
crash; all other cards and the page's structure SHALL be unchanged. This
requirement extends the page's collected sources (REQ-dash-2) and the card list
(REQ-dash-4); it changes no clause of either.

#### Acceptance Criteria

- AC1: the quests card renders each quest and subquest with the shared
  BoardStatus glyph AND text label, matching what `tob quest list` shows for
  the same ledger; never glyph alone, never color-only.
- AC2: the card is absent (not an empty shell) when the ledger holds no quests.
- AC3: all dynamic text is HTML-escaped through the page's `esc` seam; tree
  characters render correctly in the page (or their HTML-safe equivalent,
  pinned).
- AC4: the collect pass reads the same quest root `tob quest list` reads; a
  missing or unreadable ledger renders the absent card, never a crash.
- AC5: the rest of the dashboard page is unchanged (same panels, same data);
  the full test suite passes.

#### Source

Criterion TOB-18 (hi/tob.md): the orchestrator's hand-rendered quest board is
the bar for tob's own UI. This is q-18-4, the last piece of that criterion —
the dashboard quests card also delivers q-16-1 (dashboard mission control's
quests card). Delivered after q-18-1 (PR #148) and q-18-3 (PR #150).

