---
id: 2026-12-21-readme-stranger-lens-recheck-tob-0-7-0
title: "README stranger-lens re-check #9 against the installed tob 0.7.0 binary (the task text expected 0.6.0)"
type: journal
tags: [chough/journal, tob/readme, tob/review]
date: 2026-12-21
time: 2026-12-21T07:36:39Z
kind: review
links: []
actor:
  - terminal: pi-reviewer (read-only primary reviewer; the night-readme-recheck daily@00:30 daemon job's seat, started 2026-12-21T07:30:25Z)
---
# README stranger-lens re-check #9 against the installed tob 0.7.0 binary

Ninth stranger-lens pass over every example command in `README.md`. The task text
said "the installed tob binary (0.6.0)", but the installed binary is now
**0.7.0** — `~/.local/bin/tob`, mtime **2026-12-18 18:23:18**, size 8,864,288,
`tob --version` → `0.7.0` (exit 0, no update hint), `tob env` → `🍎 TobKit
v0.7.0`. **Anomaly vs #8:** the 2026-12-20 note recorded this same path at
`0.6.0` / mtime 2026-12-13 18:25, so the file was replaced after re-check #8 by
an artifact carrying an *older* mtime — consistent with an update/install that
preserves the release artifact's timestamp. What ran it is not knowable from
here; recorded as an observation.

Read-only examples ran as-is against the real config; every WRITE example was
reproduced only inside a scratch HOME (`/tmp/tob-recheck-2026-12-21`, with
`HOME` plus `TOB_CONFIG_HOME/TOB_VAULT/TOB_QUESTS/TOB_LEDGER/TOB_USAGE/
TOB_SESSIONS/TOB_PARTIES/TOB_WORKSPACE/TOB_SEATS/TOB_INSTALL_DIR/
TOB_LAUNCHAGENTS_DIR` pinned, `TOB_LAUNCHCTL_DRY_RUN=1`, and scratch git
identity env for the vault-sync commit), never against the real config. No
commits, no pushes, no gate/record commands; the tracked tree is clean and
`git status` shows only untracked journal notes. This is a **report-only
audit**, not a Chough change; same convention as re-checks #1–#8.

## Binary vs HEAD vs upstream (the headline check)

- Local HEAD: **2984ec7e** (2026-12-14 10:48:52 -0700), branch `q21-dogfood`;
  version constant `Sources/TobKit/TobKit.swift:21` = `"0.6.0"`; CHANGELOG.md
  has no 0.7.0 entry. Remote `main` HEAD is **b27f6fb6** (`git ls-remote`) —
  upstream has moved on; this checkout is behind it.
- The installed **0.7.0** binary diverges from this checkout in **both**
  directions:
  - 0.7.0 has things HEAD/README do not: the `hc` passthrough is **retired**
    (`tob --help`: "The raw `hc` passthrough is retired — `tob hc …` refuses
    plainly; tob agent, tob task and tob harness run replace it"; `hc` is
    absent from the binary's SUBCOMMANDS list; the binary's own `tob guide
    models` prints "the raw hc passthrough is retired" and launches via
    `tob harness run`), a new `task` subcommand, and `tob agent` subcommands
    `read|wait|interrupt|rm` beyond the README's `status|send|stop|do quest`.
  - 0.7.0 does **not** have this branch's q-21 fixes: all four divergences #1
    recorded in re-check #8 reproduced on 0.7.0 today — see Finding 1.
- HEAD's source still registers `hc` (`Sources/tob/Commands/Harness.swift:22-26`,
  `struct Hc`, "Forward arguments to Herdr Core"; `Sources/tob/Tob.swift:176`),
  has no `task` command, and contains no "passthrough" string. So the README
  matches HEAD's *source*, not the installed *binary*; the installed binary
  matches neither on the hc surface. `tob hc …` was **not run** (task rule: do
  not run `hc`); the retirement is evidenced by the binary's own help and
  guide output.

## Repo gates (run first, as required)

- `chough cases check` → exit **0** (`"valid": true`; 61 `TC-` entries; tracked
  `.chough/` unchanged).
- `specsync check --strict` → exit **1**. `10 specs checked: 10 passed, 67
  warning(s), 0 failed`, then `--strict mode: 67 warning(s) treated as errors`.
  First error: `specs/ci/ci.spec.md` — `⚠ 12/13 exports documented` / `⚠
  Undocumented export 'jobs.linux' from .github/workflows/ci.yml`. The bulk are
  unfilled draft/scaffold companion markers. Same counts as re-checks #4–#8 —
  pre-existing, unrelated to the README.

## Per-example results

### Read-only (run as-is, real config)

| Example | README | Exit | Outcome |
|---|---|---|---|
| `tob --version` | L63 | 0 | `0.7.0` — **no update hint** (binary is current); README L53 still says "Version 0.6.0" (Finding 1) |
| `tob env` | L88 | 0 | `🍎 TobKit v0.7.0`; workspace/vault/chough/specsync/hc lines ✓; 3-model roster + retired line ✓ |
| `tob status` | L208 | 1 | ✗ specsync in `_tob-ar`, `leif-notes`, `tob-comfy-image-glm`, `CorvidLabs` + ✗ chough status in `_tob` itself; sibling `tob-quest-flint` renders at intent stage (flag sweep) |
| `tob doctor` | L209 | 1 | `chough status exited 1: Error: 6 open sessions and no active pointer` (same six ids as #8) with the documented next-action line; specsync section warnings-only |
| `tob projects` | L210 | 0 | lists workspace projects ✓ |
| `tob vault find 'raven'` | L212 | 0 | 71 regex hit lines ✓ (same count as #8) |
| `tob vault ls` / `tob vault path` | ref | 0 / 0 | layout + `/Users/tob/Vault` ✓ |
| `tob quest list` | ref | 0 | tree glyphs (`├──`/`└──`) + status glyphs exactly as the L244 row documents ✓ |
| `tob quest handoff q-1` | L220 | 0 | goal, status, handoff, subquests ✓ |
| `tob context` / `tob context show` | L216, ref | 0 / 0 | cross-project briefing ✓ ("no open chough session" for this repo) |
| `tob context list-domains` | ref | 0 | `general`, `todo` ✓ |
| `tob quest loop` (no args) | ref | 64 | honest missing-argument usage ✓ (not run further) |
| `tob omlx status` | ref | 0 | server 0.8.5, 3 models, memory bar ✓ |
| `tob omlx status --json` | L226 | 0 | report ✓; grep `api_key`/`secret`/`sk-` → 0 hits ✓ |
| `tob agent qwen4 status --json` | L227 | 0 | per-seat JSON panel ✓; secret grep 0 hits ✓ |
| `tob agent status` | ref (L245) | 0 | 8 characters; ledger 73 rows; `hash chain verified` + `unverified until evidence is cross-checked against artifacts` ✓ (L245 claim holds on 0.7.0) |
| `tob agent status --json` (bare) | L245 | 64 | refuses as documented, but the message is the generic `Error: Unknown option '--json'` — the documented reason ("the token is taken as a seat name") never appears (R4, persists on 0.7.0) |
| `tob guide` / `tob guide models` | L229 | 0 / 0 | 4-topic picker ✓; roster + retired line ✓; the binary's guide now says the hc passthrough is retired and launches via `tob harness run` — contradicts README L230 (Finding 1) |
| `tob image list-models` | L143 | 0 | **7** models with `repo:` rows (qwen-image-2.1 seventh) — matches "Seven local models" at L387 ✓ |
| `tob image status` | ref | 0 | `ComfyUI is up at http://127.0.0.1:8188`, v0.46.0, mps ✓ |
| `tob voice list-voices` | ref | 0 | macOS voices ✓ |
| `tob ledger list` / `tob ledger verify` | ref | 0 / 0 | 73 events; `ledger ok: seq 73 event(s), head 4c3720ed…` — head identical to #6/#7/#8; real ledger unmoved |
| `tob seat list` / `tob seat show qwen4` | ref (L254) | 0 / 0 | real seats ✓ (every seat carries `runtime: pi` or `-`) |
| `tob providers list` | ref | 0 | omlx (3 models) + google (1) ✓ |
| `tob providers test omlx` | ref | 1 | `reachable … but model(s) missing from /models: flint-oQ4e` — retired-model drift, **ninth** consecutive re-check (machine config, not README) |
| `tob daemon status` | L369 | 0 | **column collision persists on 0.7.0**: tonight's own row reads `night-readme-recheckqwen4             daily@00:30   running since 2026-12-21T07:30:25Zrunning` — q-21-4's fix is in this branch, not in the released binary |
| `tob up status` | L262, L370 | 0 | real config readable: safe (started nothing); daemon running, keepalive + dashboard installed, 3 seats, 4 scheduled jobs, closing line ✓ |
| `tob morning-lessons` | L264 | 0 | **empty** (one blank line) — #8 printed the `process lessons in force:` block; data-dependent, observation only (Finding 10) |
| `tob agents` | ref (L252) | 0 | live herdr terminals listed ✓ |
| `tob hc ls` / `tob hc run …` | L146, L230 | not run | binary help: `hc` passthrough retired, "refuses plainly"; `hc` absent from SUBCOMMANDS; not invoked per the task's no-`hc` rule. README examples **fail on the installed binary** (Finding 1) |

### WRITE (scratch HOME only)

| Example | README | Exit | Outcome |
|---|---|---|---|
| `tob vault init` | L109 | 0 | creates `agents/{decisions,inbox,lessons,models,playbooks,projects}` + README ✓; **`agents/.git` NOT created** — q-21-3 (`Vault.ensureGitRepo`) is in this branch, not in 0.7.0 |
| `tob vault new inbox "first note"` | L110 | 0 | `agents/inbox/2026-12-21-first-note.md` ✓ |
| `tob vault find 'first note'` | L111 | 0 | finds it ✓ |
| `tob vault sync` | L214 | **1** | `Error: git add failed in …/vault/agents: fatal: not a git repository` — the documented quickstart→everyday path still fails on the installed binary (Finding 1(a)) |
| `tob vault index` | ref | 0 | `wrote …/agents/index.md` ✓ |
| `tob vault new inbox "…"` | L213 | 0 | accepts the placeholder literally: `2026-12-21-.md` (empty slug) (R6, persists) |
| `tob vault add scratch-human` (+ repeat) | ref (L242) | 0 / 1 | creates `people/scratch-human`; repeat refuses `already exists` ✓ |
| `tob vault read inbox/2026-12-21-first-note.md` | ref (L242) | 0 | prints the note body with front matter ✓ |
| `tob quest new "learn tob"` / `"Ship X"` / `"xp probe"` | L112, L219 | 0 / 0 / 0 | `q-1`, `q-2`, `q-3` ✓ |
| `tob quest handoff q-1` | L220 | 0 | goal/status/handoff/open-subquests ✓ |
| `tob context remember "…"` / `recall --domain general` | L217 | 0 / 0 | remembered + returned ✓ |
| `tob --as qwen quest log q-1 "…"` (fixture `tob.toml`, README-shaped) | L324 | 0 | quest log written **and a witnessed usage row paid** (`seq 1 kind usage actor qwen … witness tob/0.7.0 witnessed`) — the example verified end-to-end on 0.7.0 (placeholder quest id q-1 stands in for the example's q-20) |
| same, fixture named `seats.toml` | L324 + L164-165 | 0 | quest log still written, **no XP row**: `usage xp: not recorded (the seats file moved from seats.toml to tob.toml: …)` — basename refusal persists on 0.7.0 (Finding 6) |
| repeat same award | L337 | 0 | dedupe holds: second log line appended, ledger still `seq 1` — "One award per (seat, verb, target)" ✓ |
| `TOB_AS=bonsai tob quest done q-3` | L325 | 0 | `usage xp: no character 'bonsai' — xp refused`, quest done ✓ — unknown-name refusal exactly as L334-336 document (q-3 stands in for q-3-1) |
| `tob ledger verify` (scratch) | ref | 0 | `ledger ok: seq 1 event(s)`, head `b2b616de…` — scratch ledger only ✓ |
| `tob log "…"` / `tob log --level error "…"` | L343 | 0 / 0 | Scribe line + `[INFO]`/`[ERROR]` — both documented forms work ✓ (the row is still orphaned outside the table — Finding 11) |
| `tob seat list` (TOB_SEATS pinned to fixture with `[seats.qwen]`) | L164-165, L254 | 0 | **ignores the TOB_SEATS override** — `no seats configured at …/home/.config/tob/tob.toml` (q-21-1 red state persists on 0.7.0; Finding 1(b)) |
| `tob seat show qwen` (README-shaped fixture, no `runtime`) | L166-167, L254 | 1 | `seat qwen is incomplete: runtime, model, provider and harness are all required to bind a harness run` — the README's documented seat shape is not bindable, on 0.7.0 as on HEAD (Finding 2) |
| `tob daemon --once` (TOB_SEATS names a missing file) | L367 | 1 | plain `daemon config not found: … (create it, or point TOB_SEATS at a file with a [daemon] table and [[daemon.jobs]] entries)` ✓ |
| `tob daemon --once` (config present, `[daemon]`, no jobs) | L367 | 0 | silent exit 0 ✓ |
| `tob up status` (scratch) | L262 | 0 | jobs line correctly reads scratch config (`none configured`); daemon/keepalive/dashboard/seats lines are **real** under a scratch HOME (Finding 12) |
| `tob up status` (nonexistent / chmod-000 seats file) | L262, L370 | 0 | `scheduled jobs: none readable — The operation couldn't be completed. (TobKit.DaemonError error 0.)` — raw Foundation error leaks instead of a plain message; q-21-2's fix is in this branch, not in 0.7.0 (Finding 1(d)) |
| `tob omlx usage` (scratch HOME, no key) | L259 | 1 | `oMLX returned HTTP 401: {"detail":"Admin authentication required"}` (R8, persists) |
| `tob providers test omlx` (scratch) | ref | 1 | `no providers.toml at …/config/providers.toml — there is no built-in fallback` — honest in empty config ✓ |
| `tob image 3d input.png --restyle "…"` | L223 | 1 | `no such image at /private/tmp/tob-recheck-2026-12-21/home/input.png` (CWD-relative) — clean named error on the placeholder path ✓ (ComfyUI up; no render happened) |
| `tob voice speak "hello world"` | L224 | 0 | spoke ✓ |

### Not run (reasons)

- `tob image generate "a raven on a branch" --model flux-schnell` (L222):
  multi-gigabyte checkpoint onto the one shared GPU; surface verified via
  `--help` plus `list-models`/`status`.
- `tob onboard` (L122, L128-129): spawns/drives agent seats — forbidden for a
  read-only reviewer. Flags `--yes`, `--omlx-url`, `--quest`, `--timeout`
  verified against `--help` ✓.
- `tob hc …` (L146, L230, L257): the task forbids running `hc`; the installed
  binary's own help documents that `tob hc …` refuses plainly.
- `tob dashboard install|open|run|uninstall` (L152, L228, L260): launchd
  change / GUI window / per-minute watcher. Surface verified (`--help` exit 0).
- `tob daemon` resident loop; `tob up` bare (launchd boot). `daemon status`,
  `daemon --once`, `up status` were run.
- `tob vault push` (pushes), `tob ledger ci-sync` (network `gh` + ledger
  writes), `tob harness run`, `tob task`, `tob council party`, `tob party
  cast`, `tob agent send|stop|do|read` (spawn agents), `tob providers key`
  (Keychain write), `tob voice download|generate` (model download): surfaces
  verified via `--help`.
- `tob update [--force]` (L263): network + installs into `~/.local/bin`; the
  binary is already current, so the daily hint is no longer observable.
- Install/build lines (L59-63, L69-71, L79): verified read-only instead —
  repo URL live (`git ls-remote` exit 0, remote HEAD `b27f6fb6`),
  `scripts/install.sh` HTTP 200 (headers only, never piped to bash), `fledge`
  1.8.1 present.

## Findings (ranked)

1. **MEDIUM — the installed 0.7.0 binary and this checkout have diverged in
   both directions; the README matches the checkout's HEAD, not the installed
   binary.** (i) README documents the `hc` forward at L146 (`tob hc ls`), L230
   (`tob hc run --bg …`) and L257, and HEAD's source still registers it
   (`Sources/tob/Commands/Harness.swift:22-26`), but the installed 0.7.0
   **retired** the passthrough ("refuses plainly", absent from SUBCOMMANDS) and
   added `tob task` + `tob agent read|wait|interrupt|rm` the README does not
   know. A stranger on this machine following README L230 gets a refusal (plain,
   pointing at `tob agent`/`tob task`/`tob harness run` — TOB-6 holds). (ii)
   The released 0.7.0 lacks this branch's q-21 fixes, so all four #8
   divergences reproduced on 0.7.0 today: (a) `tob vault sync` after the
   documented `tob vault init` exits 1, `fatal: not a git repository`,
   `agents/.git` absent (README L214); (b) `tob seat list` ignores `TOB_SEATS`
   while `seat show` honors it (README L164-165); (c) `tob daemon status`
   glues JOB/SEAT/state columns — tonight's own job row reads
   `night-readme-recheckqwen4 … running since 2026-12-21T07:30:25Zrunning`
   (README L369); (d) `tob up status` on a nonexistent/unreadable seats file
   leaks the raw `TobKit.DaemonError error 0.` (README L262/L370). (iii) The
   version surfaces disagree: README L53 "Version 0.6.0" and
   `Sources/TobKit/TobKit.swift:21` = 0.6.0, installed binary 0.7.0, CHANGELOG
   without 0.7.0, remote main `b27f6fb6` ahead of local `2984ec7e`. (iv)
   Anomaly: re-check #8 (2026-12-20T07:30Z) recorded this path at 0.6.0 /
   mtime 2026-12-13 18:25; it is now 0.7.0 / mtime 2026-12-18 18:23 — replaced
   after #8 by an artifact with an older mtime. **Fix:** reconcile the branch
   with upstream main (merge/rebase so README + sources + version constant carry
   both 0.7.0's surfaces — retired hc, `task`, new agent verbs — and this
   branch's q-21 fixes), then rebuild and `fledge run install`; or reinstall a
   binary built from HEAD. Which side wins (q-21 into main vs adopting 0.7.0's
   hc retirement) is Leif's decision; this pass records neither. No README edit
   at HEAD fixes (i)–(iv) without making the README wrong for HEAD's own source.
2. **MINOR — README's documented seat shape omits `runtime`, which the binary
   requires to bind.** README L166-167: "one `[seats.<name>]` table per
   character seat with `harness`, `template`, `model`, `provider` and the
   optional `role`". A fixture written to exactly that shape is refused by
   `tob seat show` on 0.7.0 (reproduced today): "seat qwen is incomplete:
   **runtime**, model, provider and harness are all required to bind a harness
   run", and HEAD still requires the field (`Sources/TobKit/SeatsConfig.swift:39`,
   cited in re-check #8). Every real seat carries `runtime: pi`. A stranger
   following the README cannot produce a bindable seat. **Fix:** add `runtime`
   to the shape sentence at README L166-167.
3. **MINOR — `tob status` (L208) and `tob doctor` (L209) exit 1 on this
   machine** (same as #8): doctor — `chough status` reports six open sessions
   with no active pointer; status — sibling specsync failures (`_tob-ar`,
   `leif-notes`, `tob-comfy-image-glm`, `CorvidLabs`) plus this repo's own
   chough-status failure. Machine/repo-state drift, honestly propagated.
   **Fix:** `chough session use <id>` or close/archive the stale sessions; fix
   the sibling projects' specsync state.
4. **MINOR — `specsync check --strict` exits 1**: 67 warnings treated as
   errors; first is `specs/ci/ci.spec.md` undocumented export `jobs.linux`;
   bulk are unfilled draft/scaffold markers. Pre-existing, unrelated to the
   README. **Fix:** document `jobs.linux`; fill or retire the draft scaffolds.
5. **MINOR — R4 persists on 0.7.0:** bare `tob agent status --json` (README
   L245) exits 64 with the generic `Error: Unknown option '--json'`; the
   documented reason ("the token is taken as a seat name") never appears.
   Binary-side TOB-6 gap. **Fix:** special-case the bare form in the binary.
6. **INFO — F6 persists:** a `TOB_SEATS` override whose file is *named*
   `seats.toml` is refused by the XP/ledger path ("the seats file moved from
   seats.toml to tob.toml: …") while `seat show` parses the same basename;
   README L164-165 does not mention the basename constraint. Bounded impact
   (XP is display-only; the command succeeds; the message names the fix).
7. **INFO — R6 persists:** `tob vault new inbox "…"` (L213) accepts the
   placeholder literally and writes `2026-12-21-.md` (empty slug); `tob quest
   new` rejects an empty goal, vault does not.
8. **INFO — R8 persists:** `tob omlx usage` (L259) exits 1 with HTTP 401 under
   a scratch HOME (no oMLX key); the Setup table lists a "needs" for `tob omlx
   status` but not for `omlx usage`.
9. **INFO (machine drift) — `tob providers test omlx` exits 1** because
   `~/.config/tob/providers.toml` still lists retired `flint-oQ4e`, absent from
   the server's `/models`. **Ninth** consecutive re-check with this.
10. **INFO (new) — `tob morning-lessons` printed an empty block today** (exit
    0, one blank line); re-check #8 printed the `process lessons in force:`
    block. README L264's claim; data-dependent (no open process bugs / no
    learned posts this week?), observation only.
11. **INFO — README L343 is still an orphaned table row** (since 2026-12-12):
    the `tob log [--level <level>] <message>` row sits after the Usage XP
    bullets instead of inside the Command reference table. Both documented
    forms work (exit 0). **Fix:** move the row into the table.
12. **INFO (methodology / isolation leak, persists) — `tob up status` resolves
    real state under a scratch HOME.** launchctl is per-user and the dashboard
    path (`/Users/tob/local-ai-bakeoff/dashboard/index.html`) is not pinned by
    any `TOB_*` variable, so the scratch run reported the real
    daemon/keepalive/dashboard/seats state while the jobs line correctly read
    the scratch config. Read-only w.r.t. files; `TOB_LAUNCHCTL_DRY_RUN=1` set;
    no launchctl change was made.
13. **INFO (pre-existing, flagged per instructions) — whole-sentence SpecSync
    change ids** remain in the repo history: `.specsync/archive/changes/` holds
    117 entries, e.g.
    `2026-11-25-readvaultnote-resolves-symlinks-and-refuses-paths-outside-the-resolved-agents-the-refusal-says-refused-not-create-the`;
    `.specsync/changes/` itself is empty (no active change). Not from this
    re-check; future change ids should be short slugs.

Flags swept per the review brief: **trailing newlines** — all untracked journal
notes (2026-12-15 through 2026-12-20, plus this one) end with `0a`; two
**tracked** 2026-12-12 notes still lack one —
`knowledge/journal/2026-12-12-specsync-6-4-2-added-delta-refuses-to-re-verify-after-materialize.md`
and
`knowledge/journal/2026-12-12-specsync-delta-subheadings-must-be-level-4.md`
(pre-existing, committed that way). **Whole-sentence change id** — Finding 13.
**Session still at intent** — `tob status` renders sibling `tob-quest-flint` at
the intent stage ("No criteria are referenced yet"); whether code is committed
there is outside this read-only lane (separate checkout, not inspected). This
repo itself has no active chough session pointer (doctor: 6 open, no pointer).
**Recorded approvals** — none recorded, relayed or claimed by this pass; no
gate/record command was run. **Real-ledger writes** — none: every XP-bearing
run used the pinned scratch `TOB_LEDGER` (head `b2b616de…`, 1 event); the real
ledger is unchanged at 82 lines / mtime 2026-12-16 10:52:08 / head
`4c3720ed…` before and after this pass.

## Verdict

**pass** — no example crashed, no secret reached output (`omlx status --json`,
`agent qwen4 status --json` grep-clean), and every documented subcommand exists
in the installed binary except the deliberately retired `hc` (which refuses
plainly and points at its replacements). The README is accurate for this
checkout's HEAD; the headline finding is the pairing itself — the installed
0.7.0 binary and the checkout have diverged in both directions (hc/task/agent
verbs vs the q-21 fixes), so three README hc examples and four documented
behaviors diverge until the branch and the release are reconciled (Finding 1,
Leif's call), and the one genuine README defect at HEAD is Finding 2 (the seat
shape omits `runtime` — a one-line fix, MINOR, not blocking). Remaining items
are pre-existing repo-state/gate findings and INFO-level nits.
