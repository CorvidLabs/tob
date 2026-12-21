---
id: 2026-12-17-readme-stranger-lens-recheck-tob-0-6-0
title: "README stranger-lens re-check #5 against the installed tob 0.6.0 binary"
type: journal
tags: [chough/journal, tob/readme, tob/review]
date: 2026-12-17
time: 2026-12-17T07:35:00Z
kind: review
links: []
actor:
  - terminal: pi-reviewer (read-only primary reviewer; the night-readme-recheck daily@00:30 daemon job's seat, started 2026-12-17T07:30:25Z)
---
# README stranger-lens re-check #5 against the installed tob 0.6.0 binary

Fifth stranger-lens pass over every example command in `README.md`, against the
installed `tob` 0.6.0 (`~/.local/bin/tob`, mtime **2026-12-13 18:25** — the same
binary re-checks #3 and #4 tested; nothing has been rebuilt since). Read-only
examples ran as-is against the real config; every WRITE example was reproduced
only inside a scratch HOME (`/tmp/tob-recheck-2026-12-17`, with `HOME` plus
`TOB_CONFIG_HOME/TOB_VAULT/TOB_QUESTS/TOB_LEDGER/TOB_USAGE/TOB_SESSIONS/
TOB_PARTIES/TOB_WORKSPACE/TOB_SEATS/TOB_INSTALL_DIR/TOB_LAUNCHAGENTS_DIR`
pinned and `TOB_LAUNCHCTL_DRY_RUN=1`), never against the real config — with the
same documented isolation leak as re-checks #3 and #4 (Finding 10). No commits,
no pushes, no gate/record commands; `git status` shows only untracked journal
notes.

This is a **report-only audit**, not a Chough change; same convention as the
2026-12-11 through 2026-12-16 re-checks (no session created).

## Binary vs HEAD (the headline check)

- Installed binary: `~/.local/bin/tob`, mtime **2026-12-13 18:25**, `--version`
  → `0.6.0` (exit 0). Byte-identical artifact to re-checks #3/#4 — no rebuild.
- Last commit touching `Sources/` **and** `README.md`: still **8f198cf9
  2026-12-14 09:04:16 -0700** ("tob 0.6.0 dogfood: close q-21-1..q-21-5");
  `git log 8f198cf9..HEAD -- Sources/ README.md` is empty.
- The installed binary is therefore still **pre-q-21** while README documents
  post-q-21 behavior — unchanged for the third consecutive re-check. All four
  divergences reproduce empirically on today's runs (Finding 1).
- Install-surface read-only checks: `git ls-remote
  https://github.com/CorvidLabs/tob.git HEAD` → exit 0 (URL live);
  `scripts/install.sh` serves `HTTP/2 200` (headers only, never piped to bash);
  `fledge` 1.8.1 present for `fledge run install`.

## Repo gates (run first, as required)

- `chough cases check` → exit **0** (`"valid": true`).
- `specsync check --strict` → exit **1**. `10 specs checked: 10 passed,
  67 warning(s), 0 failed`, then `--strict mode: 67 warning(s) treated as
  errors`. First error: `specs/ci/ci.spec.md` — `⚠ 12/13 exports documented` /
  `⚠ Undocumented export 'jobs.linux' from .github/workflows/ci.yml`. The bulk
  are unfilled draft/scaffold companion markers. Pre-existing, unrelated to the
  README (same counts as re-check #4).

## Per-example results

### Read-only (run as-is, real config)

| Example | README | Exit | Outcome |
|---|---|---|---|
| `tob --version` | L63 | 0 | `0.6.0` ✓ (matches "Version 0.6.0" at L53); no update hint printed |
| `tob env` | L88 | 0 | tooling summary; workspace/vault/chough/specsync lines ✓ |
| `tob status` | L208 | 1 | repo's `chough status` fails (6 open sessions, no pointer — Finding 3) plus sibling-project failures: `_tob-ar` (2 failed: duplicate spec ownership of `Sources/TobKit/Omlx.swift` and `Sources/tob/Commands/Omlx.swift` across `specs/core` and `specs/omlx`), `leif-notes` (duplicate Public API rows), `CorvidLabs` (not a git repository); each with a next-action line |
| `tob doctor` | L209 | 1 | `✗ chough status failed in /Users/tob/Development/_tob (exit 1)` — same six pointerless sessions as re-check #4 (ids with doubled date prefixes, pre-existing); the specsync section is warnings-only (cached, 9 skipped + ⚠ rows), no ✗ |
| `tob projects` | L210 | 0 | lists workspace projects ✓ |
| `tob vault find 'raven'` | L212 | 0 | 65 regex hit lines ✓ |
| `tob vault ls` / `tob vault path` | ref | 0 / 0 | layout + `/Users/tob/Vault` ✓ |
| `tob quest list` | ref | 0 | tree glyphs (`├──`/`└──`) + status glyphs (✅/⬜/🟢) exactly as the L244 row documents ✓ |
| `tob quest handoff q-1` | L220 | 0 | goal, status, handoff, subquests ✓ (real vault's q-1) |
| `tob context` | L216 | 0 | cross-project briefing ✓ |
| `tob context list-domains` | ref | 0 | `general`, `todo` ✓ |
| `tob omlx status --json` | L226 | 0 | report ✓; grep for `api_key`/`secret`/`sk-` → 0 hits, no secret printed ✓ |
| `tob agent qwen4 status --json` | L227 | 0 | per-seat JSON panel ✓; secret grep 0 hits ✓ |
| `tob agent status` | ref | 0 | 8-seat roster; `hash chain verified` + `unverified until evidence is cross-checked against artifacts` ✓ (L245 claim); ledger 73 rows at run time |
| `tob agent status --json` (bare) | L245 | 64 | refuses as documented, but the message is the generic `Error: Unknown option '--json'` — never says the token was taken as a seat name (R4, unchanged) |
| `tob guide` / `tob guide models` | L229 | 0 / 0 | topic picker + 3-model roster/seat lines ✓ |
| `tob image list-models` | L143 | 0 | **7** models with `repo:` rows — matches "Seven local models" at L387 ✓ |
| `tob image status` | ref | 0 | `ComfyUI is up at http://127.0.0.1:8188`, v0.46.0, mps ✓ |
| `tob voice list-voices` | ref | 0 | macOS voices ✓ |
| `tob ledger list` / `tob ledger verify` | ref | 0 / 0 | rows render; `ledger ok: seq 73 event(s), head 4c3720ed…` ✓ (grew to 82 during the review window — Finding 13) |
| `tob seat list` / `tob seat show qwen4` | L254 | 0 / 0 | 8 real seats ✓ |
| `tob providers list` | ref | 0 | omlx (3 models) + google (1) ✓ |
| `tob providers test omlx` | ref | 1 | `reachable … but model(s) missing from /models: flint-oQ4e` — retired-model drift, **fifth** consecutive re-check (machine config, not README) |
| `tob daemon status` | L369 | 0 | **column collision still visible**: `night-readme-recheckqwen4             daily@00:30   running since 2026-12-17T07:30:25Zrunning` — q-21-4's fix is in HEAD, not in the installed binary (this very review is the job whose row is glued) |
| `tob up status` | L262, L370 | 0 | real config readable: safe (started nothing); daemon running, keepalive + dashboard installed, 3 seats, 4 scheduled jobs, closing line ✓ |
| `tob morning-lessons` | L264 | 0 | `process lessons in force:` block ✓ |
| `tob quest loop` (no args) | ref | 64 | honest missing-argument usage; `loop <id> [--interval] [--max-ticks] [--json]` bounded ✓ (not run further) |

### WRITE (scratch HOME only)

| Example | README | Exit | Outcome |
|---|---|---|---|
| `tob vault init` | L109 | 0 | creates `agents/{decisions,inbox,lessons,models,playbooks,projects}` + README ✓; **`agents/.git` NOT created** — q-21-3 (`Vault.ensureGitRepo`) is in HEAD, not in the installed binary |
| `tob vault new inbox "first note"` | L110 | 0 | `agents/inbox/2026-12-17-first-note.md` ✓ |
| `tob vault find 'first note'` | L111 | 0 | finds it ✓ |
| `tob vault sync` | L214 | **1** | `git add failed in …/vault/agents: fatal: not a git repository` — the documented quickstart→everyday path fails on the installed binary; fixed at HEAD by q-21-3 |
| `tob vault index` | ref | 0 | `wrote …/agents/index.md` ✓ |
| `tob vault new inbox "…"` | L213 | 0 | accepts the placeholder literally: `2026-12-17-.md` (empty slug) (R6, unchanged) |
| `tob quest new "learn tob"` / `"Ship X"` | L112, L219 | 0 / 0 | `q-1`, `q-2` ✓ |
| `tob quest handoff q-1` | L220 | 0 | goal/status/handoff/open-subquests ✓ |
| `tob context remember "…"` | L217 | 0 | `remembered: 2026-12-17 00:32:51 — … [domain: general]` ✓ |
| `tob context recall --domain general` | ref | 0 | returns the remembered entry ✓ |
| `tob --as qwen quest log q-1 "…"` | L324 | 0 | quest log written **and a witnessed usage row paid** (`seq 1 kind usage actor qwen … evidence usage:quest-log:q-1 … witnessed`) because the scratch `TOB_SEATS` roster names qwen — the example verified end-to-end |
| repeat same award | L338 | 0 | dedupe holds: ledger still `seq 1` — "One award per (seat, verb, target)" ✓ |
| `TOB_AS=bonsai tob quest done q-2` | L325 | 0 | `q-2 done`; `usage xp: no character 'bonsai' — xp refused` — unknown-name refusal exactly as L334-336 document ✓ |
| `tob ledger verify` (scratch) | ref | 0 | `ledger ok: seq 1 event(s)` ✓ |
| `tob log "…"` / `tob log --level error "…"` | L343 | 0 / 0 | Scribe line + `[INFO]`/`[ERROR]` — both documented forms work ✓ |
| `tob image 3d input.png --restyle "…"` | L223 | 1 | `no such image at …/input.png` — clean named error on the placeholder path ✓ (TOB-6; ComfyUI up, probe passed, no render happened) |
| `tob voice speak "hello world"` | L224 | 0 | spoke ✓ |
| `tob daemon --once` (config present, no `[daemon]` table) | L366 | 0 | silent exit 0 — nothing due, nothing failed; consistent with "non-zero if a job failed". (Re-check #4's scratch state had the config file *missing*: exit 1 with the plain `daemon config not found: …` line naming TOB_SEATS. Both branches honest; recorded for continuity.) |
| `tob up status` (scratch, readable fixture) | L262 | 0 | `scheduled jobs: none configured (add [[daemon.jobs]] to the tob config)` — plain ✓; but daemon/keepalive/dashboard state is **real** under a scratch HOME (Finding 10) |
| `tob up status` (scratch, `TOB_SEATS` → missing file) | L262 | 0 | **`scheduled jobs: none readable — The operation couldn't be completed. (TobKit.DaemonError error 0.)`** — the unreadable-config branch still leaks a raw Swift error on the installed binary (q-21-2 in HEAD targets this, unverified here); also the daemon line flipped running→not-running between scratch states, part of the same unpinned-state mess |
| `tob seat list` (TOB_SEATS pinned, with fixture) | L254, L168 | 0 | **ignores the TOB_SEATS override** — prints `no seats configured at <scratch-home>/.config/tob/tob.toml` even when `$TOB_SEATS` names a file with `[seats.qwen]` (q-21-1 red state; HEAD fixes it) |
| `tob seat show qwen` (README-shaped fixture) | L254, L166 | 1 | `show` honors TOB_SEATS (finds the seat, unlike `list`), then refuses the binding: `seat qwen is incomplete: runtime, model, provider and harness are all required to bind a harness run` — Finding 2: README's documented seat shape (L166-167) omits `runtime`, which the binary requires |
| `tob omlx usage` (scratch HOME, no key) | L259 | 1 | `oMLX returned HTTP 401: {"detail":"Admin authentication required"}` — needs the oMLX key under HOME (R8, unchanged) |
| `tob omlx usage` (real HOME, `TOB_USAGE`+`TOB_LEDGER` pinned) | L259 | 0 | wrote 1 row to the scratch `daily.jsonl` ✓; secret grep 0 hits ✓; granted no XP (no `--as`) and the scratch ledger stayed at 1 row ✓ (R7 pattern holds) |
| `tob providers test omlx` (scratch) | ref | 1 | `no providers.toml at …/config/providers.toml — there is no built-in fallback` — honest in empty config ✓ |

### Not run (reasons)

- `tob image generate "a raven on a branch" --model flux-schnell` (L222):
  multi-gigabyte checkpoint onto the one shared GPU; surface verified via
  `--help` plus `list-models`/`status`.
- `tob onboard` (L122, L128-129): spawns/drives agent seats — forbidden for a
  read-only reviewer. Flags verified at re-check #4 against `--help`
  (`--yes`, `--omlx-url`, `--quest`, `--timeout`); binary unchanged since.
- `tob hc run --bg …` (L230), `tob hc ls` (L142): forward to `hc`; the task
  forbids running `hc`. `tob hc` and `tob agents` verified as *registered* in
  the top-level help (binary unchanged since re-check #4's surface sweep).
- `tob dashboard install|run|uninstall|open` (L228, L260): launchd change /
  GUI window / per-minute watcher. Surface verified at re-check #4.
- `tob daemon` resident loop; `tob up` bare (launchd boot). `daemon status`,
  `daemon --once`, `up status` were run.
- `tob vault push` (pushes), `tob ledger ci-sync` (network `gh` + ledger
  writes), `tob harness run`, `tob council party`, `tob party cast`,
  `tob agent send|stop|do` (spawn agents), `tob providers key` (Keychain
  write), `tob voice download|generate` (model download): surfaces verified at
  re-check #4; binary unchanged.
- `tob update [--force]` (L263): network + installs into `~/.local/bin`.
- Install/build lines (L59-63, L69-71, L79): verified read-only instead —
  repo URL live (`git ls-remote` exit 0), `scripts/install.sh` HTTP/2 200
  (headers only), `fledge` 1.8.1 present.

## Findings (ranked)

1. **MEDIUM — the installed 0.6.0 binary predates HEAD (q-21), and README
   documents HEAD's behavior.** Third consecutive re-check with this. Binary
   mtime 2026-12-13 18:25; q-21 (8f198cf9) landed 2026-12-14 09:04 and changed
   README + four source files; nothing in `Sources/` or `README.md` has moved
   since. All four documented behaviors diverge on the installed binary, each
   re-reproduced in scratch today: (a) `tob vault sync` after the documented
   `tob vault init` exits 1, `fatal: not a git repository`, `agents/.git`
   absent (README L214; fix q-21-3, `Vault.ensureGitRepo`); (b) `tob seat
   list` ignores `TOB_SEATS` while `seat show` honors it (README L168's "the
   `TOB_SEATS` environment variable overrides it"; fix q-21-1,
   `SeatsConfig.swift`); (c) `tob daemon status` glues JOB/SEAT/state columns
   on long names — tonight's own job row reads
   `night-readme-recheckqwen4 … running since 2026-12-17T07:30:25Zrunning`
   (README L369; fix q-21-4, `Daemon.swift` `statusTable`); (d) `tob up
   status` leaks a raw `TobKit.DaemonError error 0` on the unreadable-config
   branch (fix q-21-2, still unverified on this binary). README needs no
   change for (a)-(d) — the artifact is stale. **Fix:** rebuild and
   `fledge run install` from HEAD; and make staleness visible — `tob
   --version` prints the same `0.6.0` before and after q-21, so no stranger
   (or checker) can tell which build is installed; embed the build commit or
   date.
2. **MINOR — README's documented seat shape omits `runtime`, which the binary
   requires to bind.** README L166-167: "one `[seats.<name>]` table per
   character seat with `harness`, `template`, `model`, `provider` and the
   optional `role`". A fixture written to exactly that shape is refused by
   `tob seat show`: "seat qwen is incomplete: **runtime**, model, provider and
   harness are all required to bind a harness run" (reproduced today). Every
   real seat carries `runtime: pi`, and HEAD still requires the field — a HEAD
   doc gap, not stale-binary noise. A stranger following the README cannot
   produce a bindable seat; the refusal at least names the missing field
   (TOB-6 holds). **Fix:** add `runtime` to the shape sentence at README
   L166-167.
3. **MINOR — `tob doctor` (L209) and `tob status` (L208) exit 1 on this
   machine.** Doctor: `chough status` reports six open sessions with no active
   pointer (the same six ids as re-check #4, including the doubled date
   prefixes). Status adds sibling-project failures: `_tob-ar` (2 failed —
   duplicate spec ownership of `Sources/TobKit/Omlx.swift` and
   `Sources/tob/Commands/Omlx.swift` across `specs/core` and `specs/omlx`),
   `leif-notes` (duplicate Public API rows), `CorvidLabs` (not a git
   repository). Repo/machine-state drift, honestly propagated. **Fix:**
   `chough session use <id>` for the session in force or close/archive the
   stale ones; fix the sibling projects' specsync state.
4. **MINOR — `specsync check --strict` exits 1**: `10 specs checked: 10
   passed, 67 warning(s), 0 failed`, strict treating the 67 warnings as
   errors. First error: `specs/ci/ci.spec.md` — undocumented export
   `jobs.linux` from `.github/workflows/ci.yml`; the bulk are unfilled
   draft/scaffold companion markers. Pre-existing, unrelated to the README.
   **Fix:** document `jobs.linux` and fill (or retire) the draft companion
   scaffolds.
5. **MINOR — R4 unchanged:** bare `tob agent status --json` (README L245)
   exits 64 with the generic `Error: Unknown option '--json'`; the documented
   reason ("the token is taken as a seat name") and a pointer to the name-first
   form never appear. TOB-6 gap. **Fix:** special-case the bare form.
6. **INFO — R6 unchanged:** `tob vault new inbox "…"` (L213) accepts the
   placeholder literally and writes `2026-12-17-.md` (empty slug); `tob quest
   new` rejects an empty goal, vault does not. **Fix:** reject empty/placeholder
   titles or mark the ellipsis as a placeholder.
7. **INFO — R8 unchanged:** `tob omlx usage` (L259) exits 1 with
   `HTTP 401: Admin authentication required` under a scratch HOME (no oMLX
   key); with the real config and only `TOB_USAGE` pinned it exits 0 and writes
   the row. The Setup table lists a "needs" for `tob omlx status` but not for
   `omlx usage`. **Fix:** add the row, or make the 401 name the missing key.
8. **INFO (machine drift) — `tob providers test omlx` exits 1** because
   `~/.config/tob/providers.toml` still lists retired `flint-oQ4e`, absent from
   the server's `/models`. **Fifth** consecutive re-check with this. **Fix:**
   drop the retired model from providers.toml.
9. **INFO — README L343 is still an orphaned table row** (since 2026-12-12):
   the `tob log [--level <level>] <message>` row sits after the Usage XP
   bullets instead of inside the Command reference table (L241-264), so it
   renders as literal pipes and `tob log` is missing from the table even though
   L45/L88 advertise it. Both documented forms work (exit 0). **Fix:** move the
   row into the table.
10. **INFO (methodology / isolation leak, re-confirmed) — `tob up status` and
    `tob dashboard open` resolve real state under a scratch HOME.** launchctl
    is per-user and the dashboard path
    (`/Users/tob/local-ai-bakeoff/dashboard/index.html`) is not pinned by any
    `TOB_*` variable, so the scratch runs reported the real daemon/keepalive/
    dashboard state; today the daemon line even flipped running→not-running
    between two scratch states. Read-only w.r.t. files; no launchctl change
    was made (`TOB_LAUNCHCTL_DRY_RUN=1` set, and neither verb installs).
    **Fix (optional):** honor a state-dir override, or say in docs that
    launchd-backed verbs read per-user state.
11. **INFO — `tob daemon --once` branch coverage across re-checks:** missing
    config file → exit 1 with the plain `daemon config not found: …` line
    naming TOB_SEATS (#4); config present but no `[daemon]` table → silent exit
    0 today ("non-zero if a job failed" — nothing failed). Both consistent with
    the docs; recorded so the next re-check does not read the difference as
    drift.
12. **INFO (pre-existing, flagged per instructions) — a whole-sentence
    SpecSync change id** remains in the repo history:
    `the-tob-0-6-0-dogfood-closes-five-gaps-seat-list-honors-the-tob-seats-override-the-way-seat-show-does-tob-up-status`
    (commit 1925c1df, `.specsync/archive/changes/`). Not from this re-check;
    future change ids should be short slugs.
13. **INFO (new this pass) — the real ledger grew 73 → 82 rows during this
    review window**, appended by another process on this machine (six live
    agent seats were running): nine `kind completion, actor none,
    unwitnessed` rows with timestamps backdated to 2026-12-16T15:45Z–17:52Z,
    i.e. written after the events they name. **This review wrote nothing to
    the real ledger** — every XP-bearing run used the pinned scratch
    `TOB_LEDGER`, and the one real-HOME run (`omlx usage`, no `--as`) grants
    nothing. Worth a look by whoever owns the backfill path: rows landing with
    backdated `ts` make "was the chain verified at seq N" audits ambiguous.

Flags swept per the review brief: no file in this pass's scope lacks a trailing
newline (the six untracked 2026-12-15/16 journal notes and this note all end
with `0a`); no approval was recorded, relayed or claimed by this pass, and no
gate/record command was run; the only "session still open" evidence is
Finding 3's six pointerless chough sessions (pre-existing repo state — the
sibling `tob-quest-flint` project also renders at stage `intent` in `tob
status`, with no evidence of committed code there, noted for completeness).

## Verdict

**pass** — no example crashed, no secret reached output (`omlx status --json`,
`agent qwen4 status --json`, `omlx usage` all grep-clean), and every documented
subcommand exists in the installed 0.6.0 binary. The README is accurate for
HEAD; the headline finding is operational — the installed binary is stale
(pre-q-21), so four documented behaviors (vault sync after init, seat list's
TOB_SEATS, daemon status columns, up-status error text) diverge until a
rebuild + `fledge run install`. The one genuine HEAD doc defect is Finding 2
(the seat shape omits the `runtime` field the binary requires) — a one-line
README fix, MINOR, not blocking. Remaining items are pre-existing
repo-state/gate findings and INFO-level nits.
