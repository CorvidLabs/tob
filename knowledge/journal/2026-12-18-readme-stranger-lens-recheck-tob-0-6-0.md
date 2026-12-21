---
id: 2026-12-18-readme-stranger-lens-recheck-tob-0-6-0
title: "README stranger-lens re-check #6 against the installed tob 0.6.0 binary"
type: journal
tags: [chough/journal, tob/readme, tob/review]
date: 2026-12-18
time: 2026-12-18T07:30:00Z
kind: review
links: []
actor:
  - terminal: pi-reviewer (read-only primary reviewer; the night-readme-recheck daily@00:30 daemon job's seat, started 2026-12-18T07:30:21Z)
---
# README stranger-lens re-check #6 against the installed tob 0.6.0 binary

Sixth stranger-lens pass over every example command in `README.md`, against the
installed `tob` 0.6.0 (`~/.local/bin/tob`, mtime **2026-12-13 18:25** — the same
binary re-checks #3/#4/#5 tested; nothing has been rebuilt since). Read-only
examples ran as-is against the real config; every WRITE example was reproduced
only inside a scratch HOME (`/tmp/tob-recheck-2026-12-18`, with `HOME` plus
`TOB_CONFIG_HOME/TOB_VAULT/TOB_QUESTS/TOB_LEDGER/TOB_USAGE/TOB_SESSIONS/
TOB_PARTIES/TOB_WORKSPACE/TOB_SEATS/TOB_INSTALL_DIR/TOB_LAUNCHAGENTS_DIR`
pinned and `TOB_LAUNCHCTL_DRY_RUN=1`), never against the real config — with the
same documented isolation leak as re-checks #3–#5 (Finding 11). No commits, no
pushes, no gate/record commands; `git status` shows only untracked journal
notes.

This is a **report-only audit**, not a Chough change; same convention as the
2026-12-11 through 2026-12-17 re-checks (no session created).

## Binary vs HEAD (the headline check)

- Installed binary: `~/.local/bin/tob`, mtime **2026-12-13 18:25**, `--version`
  → `0.6.0` (exit 0). Byte-identical artifact to re-checks #3/#4/#5 — no rebuild.
- Last commit touching `Sources/` **and** `README.md`: still **8f198cf9
  2026-12-14 09:04:16 -0700** ("tob 0.6.0 dogfood: close q-21-1..q-21-5");
  `git log 8f198cf9..HEAD -- Sources/ README.md` is empty. HEAD is 2984ec7e
  (2026-12-14 10:48:52 -0700).
- The installed binary is therefore still **pre-q-21** while README documents
  post-q-21 behavior — unchanged for the fourth consecutive re-check. Divergences
  (a)–(c) reproduce empirically on today's runs; (d) was not re-tested this pass
  (Finding 1).
- Install-surface read-only checks: `git ls-remote
  https://github.com/CorvidLabs/tob.git HEAD` → exit 0 (URL live);
  `scripts/install.sh` serves `HTTP/2 200` (headers only, never piped to bash);
  `fledge` 1.8.1 present for `fledge run install`. `tob onboard --help` carries
  the documented `--yes`, `--omlx-url`, `--quest`, `--timeout` flags (README
  L128-129).

## Repo gates (run first, as required)

- `chough cases check` → exit **0** (`"valid": true`).
- `specsync check --strict` → exit **1**. `10 specs checked: 10 passed,
  67 warning(s), 0 failed`, then `--strict mode: 67 warning(s) treated as
  errors`. First error: `specs/ci/ci.spec.md` — `⚠ 12/13 exports documented` /
  `⚠ Undocumented export 'jobs.linux' from .github/workflows/ci.yml`. The bulk
  are unfilled draft/scaffold companion markers. Pre-existing, unrelated to the
  README (same counts as re-checks #4/#5).

## Per-example results

### Read-only (run as-is, real config)

| Example | README | Exit | Outcome |
|---|---|---|---|
| `tob --version` | L63 | 0 | `0.6.0` ✓ (matches "Version 0.6.0" at L53); no update hint printed |
| `tob env` | L88 | 0 | tooling summary; workspace/vault/chough/specsync/hc lines ✓; 3-model roster + retired line ✓ |
| `tob status` | L208 | 1 | sibling-project failures: `_tob-ar` (`10 specs checked: 8 passed, 67 warning(s), 2 failed` — duplicate spec ownership of `Sources/tob/Commands/Omlx.swift` and `Sources/TobKit/Omlx.swift` across `specs/core` and `specs/omlx`), `leif-notes` (duplicate Public API rows: `canonical`, `status`, `invalidDeclarations`, `schemaVersion`, `authority`, `records`, `collections`, …); `tob-quest-flint` renders at intent stage (Finding 3) |
| `tob doctor` | L209 | 1 | `chough status exited 1: Error: 6 open sessions and no active pointer` (2026-12-06-2026-12-06-rune-party-b, 2026-12-09-2026-12-09-selfhosted-ci, 2026-12-10-2026-12-10-agent-unknown-seat, 2026-12-10-bootstrap-up-command, 2026-12-12-2026-12-12-tob19-cli-selfupdate, +1 more) with the documented next-action line; the specsync section is warnings-only (cached, 9 skipped + ⚠ rows), no ✗ |
| `tob projects` | L210 | 0 | lists workspace projects ✓ |
| `tob vault find 'raven'` | L212 | 0 | 65 regex hit lines ✓ |
| `tob vault ls` / `tob vault path` | ref | 0 / 0 | layout + `/Users/tob/Vault` ✓ |
| `tob quest list` | ref | 0 | tree glyphs (`├──`/`└──`) + status glyphs (✅/⬜/🟢/⛔) exactly as the L244 row documents ✓ |
| `tob quest handoff q-1` | L220 | 0 | goal, status, handoff, subquests ✓ (real vault's q-1) |
| `tob context` | L216 | 0 | cross-project briefing ✓ |
| `tob context list-domains` | ref | 0 | `general`, `todo` ✓ |
| `tob omlx status --json` | L226 | 0 | report ✓; grep for `api_key`/`secret`/`sk-` → 0 hits, no secret printed ✓ |
| `tob agent qwen4 status --json` | L227 | 0 | per-seat JSON panel ✓; secret grep 0 hits ✓ |
| `tob agent status` | ref | 0 | 8-seat roster; ledger 73 rows; `hash chain verified` + `unverified until evidence is cross-checked against artifacts` ✓ (L245 claim) |
| `tob agent status --json` (bare) | L245 | 64 | refuses as documented, but the message is the generic `Error: Unknown option '--json'` — never says the token was taken as a seat name (R4, unchanged) |
| `tob guide` / `tob guide models` | L229 | 0 / 0 | topic picker + 3-model roster/seat lines + retired line ✓ |
| `tob image list-models` | L143 | 0 | **7** models with `repo:` rows — matches "Seven local models" at L387 ✓ |
| `tob image status` | ref | 0 | `ComfyUI is up at http://127.0.0.1:8188`, v0.46.0, mps ✓ |
| `tob voice list-voices` | ref | 0 | macOS voices ✓ |
| `tob ledger list` / `tob ledger verify` | ref | 0 / 0 | 73 rows render; `ledger ok: seq 73 event(s), head 4c3720ed…` ✓ (see Finding 5 for the line-count correction) |
| `tob seat list` / `tob seat show qwen4` | L254 | 0 / 0 | 8 real seats ✓ |
| `tob providers list` | ref | 0 | omlx (3 models) + google (1) ✓ |
| `tob providers test omlx` | ref | 1 | `reachable … but model(s) missing from /models: flint-oQ4e` — retired-model drift, **sixth** consecutive re-check (machine config, not README) |
| `tob daemon status` | L369 | 0 | **column collision still visible**: `night-readme-recheckqwen4             daily@00:30   running since 2026-12-18T07:30:21Zrunning` — q-21-4's fix is in HEAD, not in the installed binary (this very review is the job whose row is glued) |
| `tob up status` | L262, L370 | 0 | real config readable: safe (started nothing); daemon running, keepalive + dashboard installed, 3 seats, 4 scheduled jobs, closing line ✓ |
| `tob morning-lessons` | L264 | 0 | `process lessons in force:` block ✓ |
| `tob quest loop` (no args) | ref | 64 | honest missing-argument usage; `loop <id> [--interval] [--max-ticks] [--json]` bounded ✓ (not run further) |

### WRITE (scratch HOME only)

| Example | README | Exit | Outcome |
|---|---|---|---|
| `tob vault init` | L109 | 0 | creates `agents/{decisions,inbox,lessons,models,playbooks,projects}` + README ✓; **`agents/.git` NOT created** — q-21-3 (`Vault.ensureGitRepo`) is in HEAD, not in the installed binary |
| `tob vault new inbox "first note"` | L110 | 0 | `agents/inbox/2026-12-18-first-note.md` ✓ |
| `tob vault find 'first note'` | L111 | 0 | finds it ✓ |
| `tob vault sync` | L214 | **1** | `git add failed in …/vault/agents: fatal: not a git repository` — the documented quickstart→everyday path fails on the installed binary; fixed at HEAD by q-21-3 |
| `tob vault index` | ref | 0 | `wrote …/agents/index.md` ✓ |
| `tob vault new inbox "…"` | L213 | 0 | accepts the placeholder literally: `2026-12-18-.md` (empty slug) (R6, unchanged) |
| `tob vault add scratch-human` (+ repeat) | ref (L242) | 0 / 1 | creates `people/scratch-human`; repeat refuses `already exists` — matches TC-vault-add-create-already-exists ✓ |
| `tob vault read inbox/2026-12-18-first-note.md` | ref (L242) | 0 | prints the note body with front matter ✓ |
| `tob quest new "learn tob"` / `"Ship X"` | L112, L219 | 0 / 0 | `q-1`, `q-2` ✓ |
| `tob quest handoff q-1` | L220 | 0 | goal/status/handoff/open-subquests ✓ |
| `tob context remember "…"` | L217 | 0 | `remembered: 2026-12-18 00:35:39 — … [domain: general]` ✓ |
| `tob context recall --domain general` | ref | 0 | returns the remembered entry ✓ |
| `tob --as qwen quest log q-1 "…"` | L324 | 0 | quest log written **and a witnessed usage row paid** (`seq 1 kind usage actor qwen … claim "correct tob usage" … evidence usage:quest-log:q-1 … witnessed: true`) because the scratch `TOB_SEATS` roster names qwen — the example verified end-to-end. Note: `TOB_LEDGER` is honored as a **directory** override (Finding 12) |
| repeat same award | L337 | 0 | dedupe holds: ledger still `seq 1` — "One award per (seat, verb, target)" ✓ |
| `TOB_AS=bonsai tob quest done q-2` | L325 | 0 | `q-2 done`; `usage xp: no character 'bonsai' — xp refused` — unknown-name refusal exactly as L334-336 document ✓ |
| `tob ledger verify` (scratch) | ref | 0 | `ledger ok: seq 1 event(s)` ✓ |
| `tob log "…"` / `tob log --level error "…"` | L343 | 0 / 0 | Scribe line + `[INFO]`/`[ERROR]` — both documented forms work ✓ (the row itself is still orphaned outside the table — Finding 10) |
| `tob image 3d input.png --restyle "…"` | L223 | 1 | `no such image at …/input.png` (CWD-relative) — clean named error on the placeholder path ✓ (TOB-6; ComfyUI up, probe passed, no render happened) |
| `tob voice speak "hello world"` | L224 | 0 | spoke ✓ |
| `tob daemon --once` (config file missing) | L367 | 1 | plain `daemon config not found: … (create it, or point TOB_SEATS at a file with a [daemon] table and [[daemon.jobs]] entries)` — names the pinned TOB_SEATS path ✓ |
| `tob daemon --once` (config present, no `[daemon]` table) | L367 | 0 | silent exit 0 — nothing due, nothing failed; consistent with "non-zero if a job failed" ✓ (both branches now covered across re-checks #4/#5/#6) |
| `tob up status` (scratch) | L262 | 0 | `scheduled jobs: none configured (add [[daemon.jobs]] to the tob config)` — plain ✓; but daemon/keepalive/dashboard state is **real** under a scratch HOME (Finding 11) |
| `tob seat list` (TOB_SEATS pinned, no default tob.toml) | L164-168, L254 | 0 | **ignores the TOB_SEATS override** — prints `no seats configured at <scratch-home>/.config/tob/tob.toml` even when `$TOB_SEATS` names a file with `[seats.qwen]` (q-21-1 red state; HEAD fixes it) |
| `tob seat show qwen` (README-shaped fixture) | L166-167, L254 | 1 | `show` honors TOB_SEATS (finds the seat, unlike `list`), then refuses the binding: `seat qwen is incomplete: runtime, model, provider and harness are all required to bind a harness run` — Finding 2: README's documented seat shape (L166-167) omits `runtime`, which the binary requires **at HEAD too** (`Sources/TobKit/SeatsConfig.swift:39`) |
| `tob omlx usage` (scratch HOME, no key) | L259 | 1 | `oMLX returned HTTP 401: {"detail":"Admin authentication required"}` — needs the oMLX key under HOME (R8, unchanged) |
| `tob omlx usage` (real HOME, `TOB_USAGE`+`TOB_LEDGER` pinned) | L259 | 0 | wrote 2 rows (one per model today) to the scratch `daily.jsonl` ✓; secret grep 0 hits ✓; granted no XP (no `--as`) and the scratch ledger stayed at 1 row ✓ (R7 pattern holds) |
| `tob providers test omlx` (scratch) | ref | 1 | `no providers.toml at …/config/providers.toml — there is no built-in fallback` — honest in empty config ✓ |

### Not run (reasons)

- `tob image generate "a raven on a branch" --model flux-schnell` (L222):
  multi-gigabyte checkpoint onto the one shared GPU; surface verified via
  `--help` plus `list-models`/`status`.
- `tob onboard` (L122, L128-129): spawns/drives agent seats — forbidden for a
  read-only reviewer. Flags verified against `--help` this pass.
- `tob hc run --bg …` (L230), `tob hc ls` (L146): forward to `hc`; the task
  forbids running `hc`. `tob hc` and `tob agents` verified as *registered* in
  the top-level help.
- `tob dashboard install|open|run|uninstall` (L152, L228, L260): launchd change
  / GUI window / per-minute watcher. Surface verified.
- `tob daemon` resident loop; `tob up` bare (launchd boot). `daemon status`,
  `daemon --once`, `up status` were run.
- `tob vault push` (pushes), `tob ledger ci-sync` (network `gh` + ledger
  writes), `tob harness run`, `tob council party`, `tob party cast`,
  `tob agent send|stop|do` (spawn agents), `tob providers key` (Keychain
  write), `tob voice download|generate` (model download): surfaces verified;
  binary unchanged since re-check #5.
- `tob update [--force]` (L263): network + installs into `~/.local/bin`.
- Install/build lines (L59-63, L69-71, L79): verified read-only instead —
  repo URL live (`git ls-remote` exit 0), `scripts/install.sh` HTTP/2 200
  (headers only), `fledge` 1.8.1 present.

## Findings (ranked)

1. **MEDIUM — the installed 0.6.0 binary predates HEAD (q-21), and README
   documents HEAD's behavior.** Fourth consecutive re-check with this. Binary
   mtime 2026-12-13 18:25; q-21 (8f198cf9) landed 2026-12-14 09:04 and changed
   README + four source files; nothing in `Sources/` or `README.md` has moved
   since. Three documented behaviors diverge on the installed binary, each
   re-reproduced in scratch today: (a) `tob vault sync` after the documented
   `tob vault init` exits 1, `fatal: not a git repository`, `agents/.git`
   absent (README L214; fix q-21-3, `Vault.ensureGitRepo`); (b) `tob seat
   list` ignores `TOB_SEATS` while `seat show` honors it (README L164-168's
   "the `TOB_SEATS` environment variable overrides it"; fix q-21-1,
   `SeatsConfig.swift`); (c) `tob daemon status` glues JOB/SEAT/state columns
   on long names — tonight's own job row reads
   `night-readme-recheckqwen4 … running since 2026-12-18T07:30:21Zrunning`
   (README L369; fix q-21-4, `Daemon.swift` `statusTable`). The fourth
   divergence (d, `up status` leaking a raw `TobKit.DaemonError error 0` on
   the unreadable-config branch, q-21-2) was not re-tested this pass. README
   needs no change for (a)-(c) — the artifact is stale. **Fix:** rebuild and
   `fledge run install` from HEAD; and make staleness visible — `tob
   --version` prints the same `0.6.0` before and after q-21, so no stranger
   (or checker) can tell which build is installed; embed the build commit or
   date.
2. **MINOR — README's documented seat shape omits `runtime`, which the binary
   requires to bind.** README L166-167: "one `[seats.<name>]` table per
   character seat with `harness`, `template`, `model`, `provider` and the
   optional `role`". A fixture written to exactly that shape is refused by
   `tob seat show`: "seat qwen is incomplete: **runtime**, model, provider and
   harness are all required to bind a harness run" (reproduced today), and
   HEAD still requires the field — `Sources/TobKit/SeatsConfig.swift:39` — so
   this is a HEAD doc gap, not stale-binary noise. Every real seat carries
   `runtime: pi`. A stranger following the README cannot produce a bindable
   seat; the refusal at least names the missing field (TOB-6 holds).
   **Fix:** add `runtime` to the shape sentence at README L166-167.
3. **MINOR — `tob doctor` (L209) and `tob status` (L208) exit 1 on this
   machine.** Doctor: `chough status` reports six open sessions with no active
   pointer (the same ids as re-checks #4/#5, including the doubled date
   prefixes). Status adds sibling-project failures: `_tob-ar` (2 failed —
   duplicate spec ownership of `Sources/TobKit/Omlx.swift` and
   `Sources/tob/Commands/Omlx.swift` across `specs/core` and `specs/omlx`),
   `leif-notes` (duplicate Public API rows). Machine/repo-state drift,
   honestly propagated. **Fix:** `chough session use <id>` for the session in
   force or close/archive the stale ones; fix the sibling projects' specsync
   state.
4. **MINOR — `specsync check --strict` exits 1**: `10 specs checked: 10
   passed, 67 warning(s), 0 failed`, strict treating the 67 warnings as
   errors. First error: `specs/ci/ci.spec.md` — undocumented export
   `jobs.linux` from `.github/workflows/ci.yml`; the bulk are unfilled
   draft/scaffold companion markers. Pre-existing, unrelated to the README.
   **Fix:** document `jobs.linux` and fill (or retire) the draft companion
   scaffolds.
5. **MINOR — correction to re-check #5's Finding 13: the ledger did NOT grow
   during that review window, and its rows were not backdated.** Evidence
   gathered today: `~/.local/share/tob/ledger/events.jsonl` and `head` both
   carry mtime **2026-12-16 10:52:08 -0700** (= the final event's own ts,
   2026-12-16T17:52:08Z) — the file has not been written since, and nothing
   was appended on 2026-12-17 when re-check #5 ran. The file's 82 physical
   lines are **73 event lines (seq 1–73, no duplicates, chain verifies, head
   matches) plus 9 blank lines** at physical lines 2, 4, 6, 8, 10, 12, 14, 16,
   18. The "nine `kind completion, actor none, unwitnessed` rows" #5 described
   are the pre-existing events ~65–73; `wc -l` on the ledger over-counts
   events by 9, which is what tripped the previous pass. Remaining real (but
   cosmetic) oddity: nine blank lines interleaved in the first 19 lines of a
   file tob itself wrote — harmless to `ledger verify` (it skips them) but
   worth a look at the writer, and line-count ≠ event-count is worth knowing
   before anyone audits with `wc -l`. **No tampering indication:** the chain
   is intact end-to-end and no write postdates 2026-12-16 10:52:08.
6. **MINOR — R4 unchanged:** bare `tob agent status --json` (README L245)
   exits 64 with the generic `Error: Unknown option '--json'`; the documented
   reason ("the token is taken as a seat name") and a pointer to the name-first
   form never appear. TOB-6 gap. **Fix:** special-case the bare form.
7. **INFO — R6 unchanged:** `tob vault new inbox "…"` (L213) accepts the
   placeholder literally and writes `2026-12-18-.md` (empty slug); `tob quest
   new` rejects an empty goal, vault does not. **Fix:** reject empty/placeholder
   titles or mark the ellipsis as a placeholder.
8. **INFO — R8 unchanged:** `tob omlx usage` (L259) exits 1 with
   `HTTP 401: Admin authentication required` under a scratch HOME (no oMLX
   key); with the real config and only `TOB_USAGE`/`TOB_LEDGER` pinned it exits
   0 and writes the rows. The Setup table lists a "needs" for `tob omlx
   status` but not for `omlx usage`. **Fix:** add the row, or make the 401
   name the missing key.
9. **INFO (machine drift) — `tob providers test omlx` exits 1** because
   `~/.config/tob/providers.toml` still lists retired `flint-oQ4e`, absent from
   the server's `/models`. **Sixth** consecutive re-check with this.
   **Fix:** drop the retired model from providers.toml.
10. **INFO — README L343 is still an orphaned table row** (since 2026-12-12):
    the `tob log [--level <level>] <message>` row sits after the Usage XP
    bullets instead of inside the Command reference table (L237-264), so it
    renders as literal pipes and `tob log` is missing from the table even
    though L45/L88 advertise it. Both documented forms work (exit 0).
    **Fix:** move the row into the table.
11. **INFO (methodology / isolation leak, re-confirmed) — `tob up status` and
    `tob dashboard open` resolve real state under a scratch HOME.** launchctl
    is per-user and the dashboard path
    (`/Users/tob/local-ai-bakeoff/dashboard/index.html`) is not pinned by any
    `TOB_*` variable, so the scratch runs reported the real daemon/keepalive/
    dashboard state. Read-only w.r.t. files; no launchctl change was made
    (`TOB_LAUNCHCTL_DRY_RUN=1` set, and neither verb installs).
    **Fix (optional):** honor a state-dir override, or say in docs that
    launchd-backed verbs read per-user state.
12. **INFO (new this pass) — `TOB_LEDGER` is honored as a directory override,
    not a file path.** Pinning `TOB_LEDGER=…/ledger/events.jsonl` made tob
    create `…/ledger/events.jsonl/` as a directory containing `events.jsonl`,
    `events.jsonl.lock`, and `head`. Nothing in the README documents
    `TOB_LEDGER` at all (L259 documents only `$TOB_USAGE`), and the name reads
    like a file path. **Fix:** document the env overrides next to L259, or
    accept a file path whose parent directory is used.
13. **INFO (pre-existing, flagged per instructions) — a whole-sentence
    SpecSync change id** remains in the repo history:
    `2026-12-14-the-tob-0-6-0-dogfood-closes-five-gaps-seat-list-honors-the-tob-seats-override-the-way-seat-show-does-tob-up-status`
    (`.specsync/archive/changes/`, 117 archive entries). Not from this
    re-check; future change ids should be short slugs.

Flags swept per the review brief: **trailing newlines** — all ten untracked
journal notes (2026-12-15 through 2026-12-18, including this one) end with
`0a`. **Whole-sentence change id** — Finding 13. **Session still at intent** —
`tob status` renders sibling `tob-quest-flint` at the intent stage ("No
criteria are referenced yet"); whether code is committed there is outside this
read-only lane (separate checkout, not inspected), noted from the `tob status`
output alone. **Recorded approvals** — none recorded, relayed or claimed by
this pass; no gate/record command was run. (The q-1 handoff log contains a
historical, cited Leif approval from 2026-12-10 — pre-existing quest data,
untouched.) **Real-ledger writes** — none: every XP-bearing run used the
pinned scratch `TOB_LEDGER`, and the one real-HOME run (`omlx usage`, no
`--as`) writes usage rows only, with the scratch ledger unchanged at 1 event.

## Verdict

**pass** — no example crashed, no secret reached output (`omlx status --json`,
`agent qwen4 status --json`, `omlx usage` all grep-clean), and every documented
subcommand exists in the installed 0.6.0 binary. The README is accurate for
HEAD; the headline finding is operational — the installed binary is stale
(pre-q-21), so three documented behaviors (vault sync after init, seat list's
TOB_SEATS, daemon status columns) diverge until a rebuild + `fledge run
install`. The one genuine HEAD doc defect is Finding 2 (the seat shape omits
the `runtime` field the binary requires — `Sources/TobKit/SeatsConfig.swift:39`)
— a one-line README fix, MINOR, not blocking. Finding 5 corrects a factual
error in re-check #5's ledger claim; the ledger itself is intact. Remaining
items are pre-existing repo-state/gate findings and INFO-level nits.
