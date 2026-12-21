---
id: 2026-12-15-readme-stranger-lens-recheck-tob-0-6-0
title: "README stranger-lens re-check #3 against the installed tob 0.6.0 binary"
type: journal
tags: [chough/journal, tob/readme, tob/review]
date: 2026-12-15
time: 2026-12-15T07:40:00Z
kind: review
links: []
actor:
  - terminal: pi-reviewer (read-only primary reviewer, this session)
---
# README stranger-lens re-check #3 against the installed tob 0.6.0 binary

Third stranger-lens pass over every example command in `README.md`, against the
installed `tob` 0.6.0 (`~/.local/bin/tob`, mtime **2026-12-13 18:25** — see
Finding 1: that binary predates HEAD). Read-only examples ran as-is; every WRITE
example was reproduced only inside a scratch HOME
(`/tmp/tob-readme-recheck3.8qFQP5`, with `HOME` plus
`TOB_CONFIG_HOME/TOB_VAULT/TOB_QUESTS/TOB_LEDGER/TOB_USAGE/TOB_SESSIONS/
TOB_PARTIES/TOB_WORKSPACE/TOB_SEATS/TOB_INSTALL_DIR/TOB_LAUNCHAGENTS_DIR`
pinned and `TOB_LAUNCHCTL_DRY_RUN=1`), never against the real config — with one
documented isolation leak (Finding 10). No commits, no pushes, no gate/record
commands. `git status` was empty before this note and shows only this new
untracked file after it.

This is a **report-only audit**, not a Chough change; same convention as the
2026-12-11 and 2026-12-12 re-checks (no session created).

## Binary vs HEAD (the headline check)

- Installed binary: `~/.local/bin/tob`, mtime **2026-12-13 18:25**, `--version`
  → `0.6.0`.
- Last commit touching `Sources/`: **8f198cf9 2026-12-14 09:04:16 -0700**
  ("tob 0.6.0 dogfood: close q-21-1..q-21-5"). README last touched by the same
  commit (q-21-5 README rows).
- Therefore the installed binary is **pre-q-21** while README documents
  post-q-21 behavior. Both report version `0.6.0`; nothing in the version string
  distinguishes them. Confirmed empirically below (vault sync, seat list,
  daemon status columns).

## Repo gates (run first, as required)

- `chough cases check` → exit **0** (`"valid": true`).
- `specsync check --strict` → exit **1**. Summary: `10 specs checked: 10 passed,
  67 warning(s), 0 failed`, then `--strict mode: 67 warning(s) treated as
  errors`. First error: `specs/ci/ci.spec.md` — `⚠ 12/13 exports documented` /
  `⚠ Undocumented export 'jobs.linux' from .github/workflows/ci.yml`.
  Pre-existing and unrelated to the README. The 2026-12-12 failure cause
  (duplicate spec ownership of `Sources/tob/Commands/Omlx.swift`) is **resolved**
  — 0 failed now; the strict exit is purely warnings-as-errors (draft-section
  and scaffold warnings, mostly `specs/core/core.spec.md`).

## Per-example results

### Read-only (run as-is, real config)

| Example | README | Exit | Outcome |
|---|---|---|---|
| `tob --version` | L63 | 0 | `0.6.0` ✓ (matches "Version 0.6.0" at L57) |
| `tob env` | L88 | 0 | tooling summary; roster + retired line render ✓ |
| `tob status` | L208 | 1 | honest: sibling projects fail strict specsync (`_tob-ar`, `leif-notes`, `tob-comfy-image-glm`), each with a next-action line (machine drift) |
| `tob doctor` | L209 | 1 | `✗ chough status failed in /Users/tob/Development/_tob (exit 1)` — "several open sessions (6) and no active pointer; run `chough session use <id>`". The doctor's specsync section is green (10 passed, 0 failed) |
| `tob projects` | L210 | 0 | lists workspace projects ✓ |
| `tob vault find 'raven'` | L212 | 0 | regex hits ✓ |
| `tob vault ls` / `tob vault path` | ref | 0 / 0 | layout + `/Users/tob/Vault` ✓ |
| `tob context` | L216 | 0 | cross-project briefing ✓ |
| `tob context list-domains` | ref | 0 | `general`, `todo` ✓ |
| `tob quest list` | ref | 0 | tree glyphs (`├──`/`└──`) + status glyphs exactly as L244 documents ✓ |
| `tob quest handoff q-1` | L220 | 0 | goal, status, handoff, log lines ✓ |
| `tob omlx status --json` | L226 | 0 | report ✓; grepped JSON for `api_key`/`secret`/`sk-` → 0 hits, no secret printed ✓ |
| `tob agent qwen4 status --json` | L227 | 0 | per-seat JSON panel ✓ — the 2026-12-12 seat-name drift (R5) is fixed in the README |
| `tob agent status` | ref | 0 | roster panel, `hash chain verified`, `unverified until evidence is cross-checked` ✓ |
| `tob guide` / `tob guide models` | L229 | 0 / 0 | topic picker + roster ✓ |
| `tob image list-models` | L143 | 0 | **7** models — matches "Seven local models" ✓ |
| `tob image status` | ref | 0 | `ComfyUI is up at http://127.0.0.1:8188`, v0.46.0, mps ✓ |
| `tob voice list-voices` | ref | 0 | macOS voices ✓ |
| `tob ledger list` / `tob ledger verify` | ref | 0 / 0 | 59 rows; `ledger ok: seq 59 event(s), head 2a9e9856…` ✓ |
| `tob seat list` / `tob seat show qwen4` | ref | 0 / 0 | 8 real seats ✓ |
| `tob providers list` | ref | 0 | omlx + google ✓ |
| `tob providers test omlx` | ref | 1 | `reachable … but model(s) missing from /models: flint-oQ4e` — retired-model drift, third consecutive re-check (machine config, not README) |
| `tob daemon status` | L369 | 0 | **column collision still visible**: `night-readme-recheckqwen4             daily@00:30   running since 2026-12-15T07:30:15Zrunning` — q-21-4's fix is in HEAD, not in the installed binary |
| `tob up status` | L262, L370 | 0 | safe (started nothing): daemon running, keepalive + dashboard installed, seats, scheduled jobs, closing line ✓ |
| `tob morning-lessons` | L264 | 0 | `process lessons in force:` block ✓; README row matches `--help` verbatim (q-21-5) |
| `tob agent status --json` (bare) | L245 | 64 | refuses as documented, but the message is the generic `Error: Unknown option '--json'` — it never says the token was taken as a seat name (R4, unchanged) |
| `tob quest loop` (no args) | ref | 64 | honest missing-argument usage; `loop <id> [--interval] [--max-ticks] [--json]` bounded ✓ (not run further) |

### WRITE (scratch HOME only)

| Example | README | Exit | Outcome |
|---|---|---|---|
| `tob vault init` | L109 | 0 | creates `agents/{decisions,inbox,lessons,models,playbooks,projects}` + README ✓; **`agents/.git` NOT created** — q-21-3 (`Vault.ensureGitRepo`) is in HEAD, not in the installed binary |
| `tob vault new inbox "first note"` | L110 | 0 | `agents/inbox/2026-12-15-first-note.md` ✓ |
| `tob vault find 'first note'` | L111 | 0 | finds it ✓ |
| `tob vault sync` | L214 | **1** | `git add failed in …/vault/agents: fatal: not a git repository` — the documented quickstart→everyday path fails on the installed binary; fixed at HEAD by q-21-3 |
| `tob vault index` | ref | 0 | `wrote …/agents/index.md` ✓ |
| `tob vault new inbox "…"` | L213 | 0 | accepts the placeholder literally: `title: …` and empty-slug `2026-12-15-.md` (R6, unchanged) |
| `tob quest new "learn tob"` / `"Ship X"` | L112, L219 | 0 / 0 | `q-1`, `q-2` ✓ |
| `tob quest handoff q-1` | L220 | 0 | goal/status/handoff/open-subquests ✓ |
| `tob context remember "…"` | L217 | 0 | `remembered: … [domain: general]` ✓ |
| `tob --as qwen quest log q-1 "…"` | L324 | 0 | quest log written **and a witnessed usage row paid** (`seq 1 kind usage actor qwen … evidence usage:quest-log:q-1 … witnessed`) because the scratch `TOB_SEATS` roster names qwen — the example verified end-to-end, stronger than the 2026-12-12 pass (which had no roster) |
| repeat same award | L339 | 0 | dedupe holds: ledger still `seq 1` — "One award per (seat, verb, target)" ✓ |
| `TOB_AS=bonsai tob quest done q-2` | L325 | 0 | `q-2 done`; `usage xp: no character 'bonsai' — xp refused` — unknown-name refusal exactly as L334-336 document ✓ |
| `tob ledger verify` (scratch) | ref | 0 | `ledger ok: seq 1 event(s)` ✓ |
| `tob log "…"` / `tob log --level error "…"` | L343 | 0 / 0 | Scribe line + `[INFO]`/`[ERROR]` — both documented forms work ✓ |
| `tob image 3d input.png --restyle "…"` | L223 | 1 | `no such image at …/input.png` — clean named error on the placeholder path ✓ (TOB-6) |
| `tob voice speak "hello world"` | L224 | 0 | spoke ✓ |
| `tob daemon --once` (no config) | L367 | 0 | **exits 0 with no output at all** — honest, but silent where `tob up status` prints "none configured (add [[daemon.jobs]] …)" for the same state |
| `tob up status` (scratch) | L262 | 0 | `scheduled jobs: none configured (add [[daemon.jobs]] to the tob config)` — clean hint; q-21-2's placeholder path (DaemonError catch) was **not** exercised because the no-config branch handles this case; the fix is in HEAD, unverified against the stale binary, no user-facing failure observed |
| `tob seat list` (TOB_SEATS pinned) | L254 | 0 | `no seats configured at <scratch-home>/.config/tob/tob.toml` — **ignores the TOB_SEATS override** (q-21-1 red state; HEAD fixes it) |
| `tob seat show qwen` (TOB_SEATS pinned) | L254 | 1 | resolves the override (finds `qwen`), then honestly flags the fixture's incomplete binding (`runtime` missing) — `show` honors TOB_SEATS, `list` does not, on this binary |
| `tob omlx usage` (full scratch) | L259 | 1 | `oMLX returned HTTP 401: {"detail":"Admin authentication required"}` — needs the oMLX key under HOME (R8, unchanged) |
| `tob omlx usage` (real HOME, `TOB_USAGE` pinned) | L259 | 0 | `wrote 1 row(s) to /tmp/…/daily.jsonl` ✓; secret grep 0 hits ✓ (R7 pattern holds) |
| `tob providers test omlx` (scratch) | ref | 1 | `no providers.toml at …/config/providers.toml — there is no built-in fallback` — honest in empty config ✓ |
| `tob dashboard open` (scratch) | L228 | 0 | `Opened /Users/tob/local-ai-bakeoff/dashboard/index.html` — resolved and opened the **real** dashboard (see Finding 10: path/state not HOME-pinned); read-only, one window, no launchctl change |

### Not run (reasons)

- `tob image generate "a raven on a branch" --model flux-schnell` (L222):
  multi-gigabyte checkpoint onto the one shared GPU; surface verified via
  `--help` (`--model`, `--backend`, `--out`, `--seed`, `--timeout`) plus
  `list-models`/`status`.
- `tob onboard` (L122, L128-129): spawns/drives agent seats. `--help` confirms
  the documented flags exactly: `--yes`, `--omlx-url` (default
  `http://127.0.0.1:8000`), `--quest`, `--timeout` (default 600).
- `tob hc run --bg …` (L230), `tob hc ls` (L142), `tob agents` (L247): forward
  to / shell `hc`; the task forbids running `hc` and starting agents.
  `tob agents` verified as *registered* via its own `--help`.
- `tob dashboard install|run|uninstall` (L228, L260): launchd change /
  per-minute watcher. `open` was exercised in scratch (above).
- `tob daemon` resident loop; `tob up` bare (launchd boot). `daemon status`,
  `daemon --once`, `up status` were run.
- `tob vault push` (pushes), `tob ledger ci-sync` (network `gh` + ledger
  writes), `tob harness run`, `tob council party`, `tob party cast`,
  `tob agent send|stop|do` (spawn agents): subcommand surfaces verified via
  `--help`.
- `tob update [--force]` (L263): network + installs into `~/.local/bin`;
  `--help` verified, README row matches it verbatim (q-21-5).
- Install/build lines (L60-63, L69-71, L79): would modify the system or hit the
  network destructively. Verified read-only instead: repo URL live
  (`git ls-remote` exit 0), `scripts/install.sh` serves HTTP 200 (headers only,
  never piped to bash), `fledge` 1.8.1 present for `fledge run install`.

### Documented subcommand surfaces vs the binary (`--help` only)

All match README L242-264: `vault init|add|new|find|read|ls|index|sync|push|path`
✓ (help confirms agents/ "is its own git repo" — the claim q-21-3 makes true at
HEAD), `context show|remember|recall|list-domains` ✓,
`quest new|side|sub|list|handoff|loop|log|done|sub-done|block` ✓,
`image generate|list-models|status|3d` ✓,
`voice speak|generate|list-voices|download` ✓, `ledger list|verify|ci-sync` ✓,
`providers list|key|test` ✓, `seat list|show` ✓, `omlx status|usage` ✓,
`dashboard run|open|install|uninstall` ✓, `agent status|send|stop|do` ✓,
`harness run` ✓, `council party` ✓, `party cast` ✓, `agents` registered ✓,
`log [--level <level>] <message>` ✓ (usage string matches L343 exactly).
q-21-5 verified: the README rows for `tob up`, `tob update`,
`tob morning-lessons` match the binary's own `--help` OVERVIEW text (including
the single quotes around 'process lessons in force' and "+").

## Findings (ranked)

1. **MEDIUM — the installed 0.6.0 binary predates HEAD (q-21), and README
   documents HEAD's behavior.** Binary mtime 2026-12-13 18:25; q-21
   (8f198cf9) landed 2026-12-14 09:04 and changed README + four source files.
   Four documented behaviors diverge on the installed binary, each reproduced in
   scratch above: (a) `tob vault sync` after the documented `tob vault init`
   exits 1, `fatal: not a git repository` (README L214; fix q-21-3,
   `Sources/TobKit/Vault.swift` `ensureGitRepo`); (b) `tob seat list` ignores
   `TOB_SEATS` while `seat show` honors it (README L254; fix q-21-1,
   `Sources/TobKit/Seat.swift`); (c) `tob daemon status` glues JOB/SEAT/state
   columns on long names (README L369; fix q-21-4,
   `Sources/TobKit/Daemon.swift` `statusTable`); (d) q-21-2's plain
   `DaemonError` message in `tob up status` is unverified on this binary (the
   no-config branch happens to print a clean hint instead). README needs no
   change for any of these — the artifact is stale. **Fix:** rebuild and
   `fledge run install` from HEAD; and make staleness visible — `tob --version`
   prints the same `0.6.0` before and after q-21, so no stranger (or checker)
   can tell which build is installed; embed the build commit or date.
2. **MINOR — `tob doctor` (L209) exits 1 on this repository** because
   `chough status` reports "several open sessions (2026-12-06-rune-party-b,
   2026-12-09-selfhosted-ci, 2026-12-10-agent-unknown-seat,
   2026-12-10-bootstrap-up-command, 2026-12-12-tob19-cli-selfupdate,
   2026-12-12-tob20-morning-lessons) and no active pointer". Repo-state drift,
   honestly propagated with a next-action line. **Fix:** `chough session use
   <id>` for the session in force, or close/archive the stale ones. (The
   2026-12-12 doctor failure cause — specsync duplicate ownership — is gone.)
3. **MINOR — `specsync check --strict` exits 1**: `10 specs checked: 10 passed,
   67 warning(s), 0 failed`, with strict treating the 67 warnings as errors.
   First error: `specs/ci/ci.spec.md` — undocumented export `jobs.linux` from
   `.github/workflows/ci.yml`; the bulk are unfilled draft/scaffold sections in
   `specs/core/core.spec.md`. Pre-existing, unrelated to the README. **Fix:**
   document `jobs.linux` and fill (or retire) the draft companion scaffolds.
4. **MINOR — R4 unchanged:** bare `tob agent status --json` (README L245) exits
   64 with the generic `Error: Unknown option '--json'`; the documented reason
   ("the token is taken as a seat name") and a pointer to the name-first form
   never appear. TOB-6 gap. **Fix:** special-case the bare form.
5. **INFO — R6 unchanged:** `tob vault new inbox "…"` (L213) accepts the
   placeholder literally and writes `2026-12-15-.md` (empty slug) with
   `title: …`; `tob quest new` rejects an empty goal, vault does not. **Fix:**
   reject empty/placeholder titles or mark the ellipsis as a placeholder.
6. **INFO — R8 unchanged:** `tob omlx usage` (L259) exits 1 with
   `HTTP 401: Admin authentication required` under a scratch HOME (no oMLX key);
   with the real config and only `TOB_USAGE` pinned it exits 0 and writes the
   row. The Setup table lists a "needs" for `tob omlx status` but not for
   `omlx usage`. **Fix:** add the row, or make the 401 name the missing key.
7. **INFO (machine drift) — `tob providers test omlx` exits 1** because
   `~/.config/tob/providers.toml` still lists retired `flint-oQ4e`, absent from
   the server's `/models`. Third consecutive re-check with this. **Fix:** drop
   the retired model from providers.toml.
8. **INFO (machine drift) — `tob status` (L208) exits 1** because three sibling
   projects fail strict specsync; each failure carries a per-project next
   action. Expected workspace-wide behavior.
9. **INFO — README L343 is still an orphaned table row** (2026-12-12 Finding
   6): `| \`tob log [--level <level>] <message>\` | Emit a Scribe log line |`
   sits after the Usage XP bullets instead of inside the Command reference
   table (L235-264), so it renders as literal pipes and `tob log` is missing
   from the table even though L45/L94 advertise it. Both documented forms work
   (exit 0). **Fix:** move the row into the table.
10. **INFO (methodology / isolation leak) — `tob up status` and
    `tob dashboard open` resolve real state under a scratch HOME.** launchctl
    is per-user and the dashboard path
    (`/Users/tob/local-ai-bakeoff/dashboard/index.html`) is not pinned by any
    `TOB_*` variable, so the scratch runs reported the real daemon
    ("daemon: running", keepalive installed) and `dashboard open` opened the
    real page once. Both are read-only w.r.t. files, no launchctl change was
    made (`TOB_LAUNCHCTL_DRY_RUN=1` set, and neither verb installs), but future
    scratch re-checks should know HOME alone does not isolate these two verbs.
    **Fix (optional):** honor a `TOB_DASHBOARD`/state-dir override, or say in
    docs that launchd-backed verbs read per-user state.
11. **INFO — `tob daemon --once` with no config exits 0 with zero output**,
    while `tob up status` prints "none configured (add [[daemon.jobs]] to the
    tob config)" for the same state. TOB-6 prefers the plain line. **Fix:**
    print the same hint from `--once`.
12. **INFO (pre-existing, flagged per instructions) — a whole-sentence SpecSync
    change id** is visible in the repo records:
    `the-tob-0-6-0-dogfood-closes-five-gaps-seat-list-honors-the-tob-seats-override-the-way-seat-show-does-tob-up-status`
    (commit 1925c1df, `.specsync/archive/changes/…`). Not from this re-check;
    future change ids should be short slugs.

Resolved since the 2026-12-12 note: R1 (`tob up` now documented at L262 + L370,
rows match `--help`), R5 (L227's `qwen4` example runs, exit 0), and the doctor's
specsync duplicate-ownership cause (0 failed now).

## Verdict

**pass** — no example crashed, no secret reached output (`omlx status --json`,
`omlx usage` both grep-clean), and every documented subcommand exists in the
installed 0.6.0 binary. The README is accurate for HEAD; the top finding is an
operational one — the installed binary is stale (pre-q-21), so four documented
behaviors (vault sync after init, seat list's TOB_SEATS, daemon status columns,
up-status error text) diverge until a rebuild + `fledge run install`. If the
acceptance bar were "README behavior on this machine as installed right now",
those four divergences would block; as a review of the README document itself,
they are Finding 1's reinstall action, not doc defects. Remaining items are two
pre-existing MINOR repo-state/gate findings and INFO-level doc/message nits.
