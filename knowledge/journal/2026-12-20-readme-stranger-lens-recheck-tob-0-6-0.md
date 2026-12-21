---
id: 2026-12-20-readme-stranger-lens-recheck-tob-0-6-0
title: "README stranger-lens re-check #8 against the installed tob 0.6.0 binary"
type: journal
tags: [chough/journal, tob/readme, tob/review]
date: 2026-12-20
time: 2026-12-20T07:30:20Z
kind: review
links: []
actor:
  - terminal: pi-reviewer (read-only primary reviewer; the night-readme-recheck daily@00:30 daemon job's seat, started 2026-12-20T07:30:20Z)
---
# README stranger-lens re-check #8 against the installed tob 0.6.0 binary

Eighth stranger-lens pass over every example command in `README.md`, against the
installed `tob` 0.6.0 (`~/.local/bin/tob`, mtime **2026-12-13 18:25** — the same
binary re-checks #3–#7 tested; nothing has been rebuilt since). Read-only examples
ran as-is against the real config; every WRITE example was reproduced only inside a
scratch HOME (`/tmp/tob-recheck-2026-12-20`, with `HOME` plus
`TOB_CONFIG_HOME/TOB_VAULT/TOB_QUESTS/TOB_LEDGER/TOB_USAGE/TOB_SESSIONS/
TOB_PARTIES/TOB_WORKSPACE/TOB_SEATS/TOB_INSTALL_DIR/TOB_LAUNCHAGENTS_DIR` pinned
and `TOB_LAUNCHCTL_DRY_RUN=1`), never against the real config — with the same
documented isolation leak as re-checks #3–#7 (Finding 11). No commits, no pushes,
no gate/record commands; `git status` shows only untracked journal notes and a
clean tracked tree.

This is a **report-only audit**, not a Chough change; same convention as the
2026-12-11 through 2026-12-19 re-checks (no session created).

## Binary vs HEAD (the headline check)

- Installed binary: `~/.local/bin/tob`, mtime **2026-12-13 18:25**, `--version`
  → `0.6.0` (exit 0). Byte-era artifact identical to re-checks #3–#7 — no rebuild.
- **New since #7:** the daily update hint now prints on `tob --version`:
  `ℹ️ tob 0.7.0 is available — run \`tob update\`` (absent in #7 — 0.7.0 was
  published in the last day). It did not install anything, matching README L263
  ("The daily hint on `tob --version` and `tob status` never installs by
 itself"). The hint did **not** appear on today's `tob status` or `tob doctor`
  runs — consistent with a once-per-day throttle whose first show was the
  `--version` call earlier in this pass; observation only. README L53
  ("**Version 0.6.0.**") still matches the installed binary.
- Last commit touching `Sources/` **and** `README.md`: still **8f198cf9
  2026-12-14 09:04:16 -0700** ("tob 0.6.0 dogfood: close q-21-1..q-21-5");
  `git log 8f198cf9..HEAD -- Sources/ README.md` is empty. HEAD is 2984ec7e
  (2026-12-14 10:48:52 -0700).
- The installed binary is therefore still **pre-q-21** while README documents
  post-q-21 behavior — unchanged for the sixth consecutive re-check. All four
  divergences (a)–(d) reproduced empirically on today's runs; (d) was re-tested
  for the first time since #6 (Finding 1).
- Install-surface read-only checks: `git ls-remote
  https://github.com/CorvidLabs/tob.git HEAD` → exit 0 (URL live);
  `scripts/install.sh` serves `HTTP 200` (headers only, never piped to bash);
  `fledge` 1.8.1 present for `fledge run install`. `tob onboard --help` carries
  the documented `--yes`, `--omlx-url`, `--quest`, `--timeout` flags (README
  L128-129). Top-level help registers every documented verb (hc, agents,
  council, harness, dashboard, update included).

## Repo gates (run first, as required)

- `chough cases check` → exit **0** (`"valid": true`; 61 `TC-` case entries by
  `grep -c '"id": "TC-'` — tracked `.chough/` is unchanged, `git status` clean,
  so no drift; #7's note quoted a different count method).
- `specsync check --strict` → exit **1**. `10 specs checked: 10 passed,
  67 warning(s), 0 failed`, then `--strict mode: 67 warning(s) treated as
  errors`. First error: `specs/ci/ci.spec.md` — `⚠ 12/13 exports documented` /
  `⚠ Undocumented export 'jobs.linux' from .github/workflows/ci.yml`. The bulk
  are unfilled draft/scaffold companion markers. Pre-existing, unrelated to the
  README (same counts as re-checks #4–#7).

## Per-example results

### Read-only (run as-is, real config)

| Example | README | Exit | Outcome |
|---|---|---|---|
| `tob --version` | L63 | 0 | `0.6.0` ✓ (matches "Version 0.6.0" at L53); **0.7.0 update hint now prints** (new since #7; installs nothing) |
| `tob env` | L88 | 0 | tooling summary; workspace/vault/chough/specsync/hc lines ✓; 3-model roster + retired line ✓ |
| `tob status` | L208 | 1 | sibling-project failures: ✗ specsync check in `_tob-ar`, `leif-notes`, `tob-comfy-image-glm`, `CorvidLabs`, plus ✗ chough status in `_tob` itself; `tob-quest-flint` renders at intent stage (flag sweep) |
| `tob doctor` | L209 | 1 | `chough status exited 1: Error: 6 open sessions and no active pointer` (2026-12-06-2026-12-06-rune-party-b, 2026-12-09-2026-12-09-selfhosted-ci, 2026-12-10-2026-12-10-agent-unknown-seat, 2026-12-10-bootstrap-up-command, 2026-12-12-2026-12-12-tob19-cli-selfupdate, +1 more) with the documented next-action line; the specsync section is warnings-only (cached, 9 skipped + ⚠ rows), no ✗ |
| `tob projects` | L210 | 0 | lists workspace projects ✓ |
| `tob vault find 'raven'` | L212 | 0 | 71 regex hit lines ✓ |
| `tob vault ls` / `tob vault path` | ref | 0 / 0 | layout + `/Users/tob/Vault` ✓ |
| `tob quest list` | ref | 0 | tree glyphs (`├──`/`└──`) + status glyphs (✅/⬜) exactly as the L244 row documents ✓ |
| `tob quest handoff q-1` | L220 | 0 | goal, status, handoff, subquests ✓ (real vault's q-1) |
| `tob context` | L216 | 0 | cross-project briefing ✓ ("no open chough session" for this repo) |
| `tob context list-domains` | ref | 0 | `general`, `todo` ✓ |
| `tob omlx status --json` | L226 | 0 | report ✓; grep for `api_key`/`secret`/`sk-` → 0 hits, no secret printed ✓ |
| `tob agent qwen4 status --json` | L227 | 0 | per-seat JSON panel ✓; secret grep 0 hits ✓ |
| `tob agent status` | ref | 0 | ledger 73 rows; `hash chain verified` + `unverified until evidence is cross-checked against artifacts` ✓ (L245 claim) |
| `tob agent status --json` (bare) | L245 | 64 | refuses as documented, but the message is the generic `Error: Unknown option '--json'` — never says the token was taken as a seat name (R4, unchanged) |
| `tob guide` / `tob guide models` | L229 | 0 / 0 | topic picker + 3-model roster/seat lines + retired line ✓ |
| `tob image list-models` | L143 | 0 | **7** models with `repo:` rows — matches "Seven local models" at L387 ✓ |
| `tob image status` | ref | 0 | `ComfyUI is up at http://127.0.0.1:8188`, v0.46.0, mps ✓ |
| `tob voice list-voices` | ref | 0 | macOS voices ✓ |
| `tob ledger list` / `tob ledger verify` | ref | 0 / 0 | 73 rows render; `ledger ok: seq 73 event(s), head 4c3720ed…` ✓ — head identical to re-checks #6/#7: the real ledger has not moved since 2026-12-16 10:52:08 |
| `tob seat list` / `tob seat show qwen4` | L254 | 0 / 0 | real seats ✓ |
| `tob providers list` | ref | 0 | omlx (3 models) + google (1) ✓ |
| `tob providers test omlx` | ref | 1 | `reachable … but model(s) missing from /models: flint-oQ4e` — retired-model drift, **eighth** consecutive re-check (machine config, not README) |
| `tob daemon status` | L369 | 0 | **column collision still visible**: `night-readme-recheckqwen4             daily@00:30   running since 2026-12-20T07:30:20Zrunning` — q-21-4's fix is in HEAD, not in the installed binary (this very review is the job whose row is glued) |
| `tob up status` | L262, L370 | 0 | real config readable: safe (started nothing); daemon running, keepalive + dashboard installed, 3 seats, 4 scheduled jobs, closing line ✓ |
| `tob morning-lessons` | L264 | 0 | `process lessons in force:` block ✓ |
| `tob quest loop` (no args) | ref | 64 | honest missing-argument usage; `loop <id> [--interval] [--max-ticks] [--json]` bounded ✓ (not run further) |

### WRITE (scratch HOME only)

| Example | README | Exit | Outcome |
|---|---|---|---|
| `tob vault init` | L109 | 0 | creates `agents/{decisions,inbox,lessons,models,playbooks,projects}` + README ✓; **`agents/.git` NOT created** — q-21-3 (`Vault.ensureGitRepo`) is in HEAD, not in the installed binary |
| `tob vault new inbox "first note"` | L110 | 0 | `agents/inbox/2026-12-20-first-note.md` ✓ |
| `tob vault find 'first note'` | L111 | 0 | finds it ✓ |
| `tob vault sync` | L214 | **1** | `Error: git add failed in …/vault/agents: fatal: not a git repository` — the documented quickstart→everyday path fails on the installed binary; fixed at HEAD by q-21-3 |
| `tob vault index` | ref | 0 | `wrote …/agents/index.md` ✓ |
| `tob vault new inbox "…"` | L213 | 0 | accepts the placeholder literally: `2026-12-20-.md` (empty slug) (R6, unchanged) |
| `tob vault add scratch-human` (+ repeat) | ref (L242) | 0 / 1 | creates `people/scratch-human`; repeat refuses `already exists` — matches TC-vault-add-create-already-exists ✓ |
| `tob vault read inbox/2026-12-20-first-note.md` | ref (L242) | 0 | prints the note body with front matter ✓ |
| `tob quest new "learn tob"` / `"Ship X"` | L112, L219 | 0 / 0 | `q-1`, `q-2` ✓ |
| `tob quest handoff q-1` | L220 | 0 | goal/status/handoff/open-subquests ✓ |
| `tob context remember "…"` | L217 | 0 | `remembered: 2026-12-20 00:32:38 — … [domain: general]` ✓ |
| `tob context recall --domain general` | ref | 0 | returns the remembered entry ✓ |
| `tob --as qwen quest log q-1 "…"` (fixture named `tob.toml`) | L324 | 0 | quest log written **and a witnessed usage row paid** (`seq 1`, actor qwen) because the scratch `TOB_SEATS` roster names qwen — the example verified end-to-end (placeholder quest id q-1 stands in for the example's q-20). `TOB_LEDGER` pinned as a directory: layout `ledger/{events.jsonl,events.jsonl.lock,head}` ✓ |
| same, fixture named `seats.toml` | L324 + L164-165 | 0 | quest log still written, but **no XP row**: `usage xp: not recorded (the seats file moved from seats.toml to tob.toml: …/seats.toml (rename or move it, then re-run))` — the XP/ledger path refuses a `TOB_SEATS` target whose **basename** is `seats.toml` (`SeatsConfig.swift:45`, still at HEAD), while `seat show` parses the same basename fine (Finding 6) |
| repeat same award | L337 | 0 | dedupe holds: quest log appends a second line, ledger still `seq 1` — "One award per (seat, verb, target)" ✓ |
| `TOB_AS=bonsai tob quest done q-3` | L325 | 0 | quest done; `usage xp: no character 'bonsai' — xp refused` — unknown-name refusal exactly as L334-336 document ✓ |
| `tob ledger verify` (scratch) | ref | 0 | `ledger ok: seq 1 event(s)` ✓ |
| `tob log "…"` / `tob log --level error "…"` | L343 | 0 / 0 | Scribe line + `[INFO]`/`[ERROR]` — both documented forms work ✓ (the row itself is still orphaned outside the table — Finding 10) |
| `tob image 3d input.png --restyle "…"` | L223 | 1 | `no such image at /private/tmp/tob-recheck-2026-12-20/input.png` (CWD-relative) — clean named error on the placeholder path ✓ (TOB-6; ComfyUI up, no render happened) |
| `tob voice speak "hello world"` | L224 | 0 | spoke ✓ |
| `tob daemon --once` (TOB_SEATS names a missing file) | L367 | 1 | plain `daemon config not found: … (create it, or point TOB_SEATS at a file with a [daemon] table and [[daemon.jobs]] entries)` — names the resolved config path ✓ |
| `tob daemon --once` (config present, `[daemon]` table, no jobs) | L367 | 0 | silent exit 0 — nothing due, nothing failed; consistent with "non-zero if a job failed" ✓ |
| `tob up status` (scratch) | L262 | 0 | `scheduled jobs: none configured (add [[daemon.jobs]] to the tob config)` — plain ✓; but daemon/keepalive/dashboard state is **real** under a scratch HOME (Finding 11) |
| `tob up status` (unreadable seats file) | L262, L370 | 0 | **divergence (d) re-tested for the first time since #6**: `scheduled jobs: none readable — The operation couldn't be completed. (TobKit.DaemonError error 0.)` — the raw Foundation error leaks instead of a plain message; q-21-2's fix is in HEAD, not in the installed binary |
| `tob seat list` (TOB_SEATS pinned, file has `[seats.qwen]`) | L164-165, L254 | 0 | **ignores the TOB_SEATS override** — prints `no seats configured at …/home/.config/tob/tob.toml` even when `$TOB_SEATS` names a file with `[seats.qwen]` (q-21-1 red state; HEAD fixes it) |
| `tob seat show qwen` (README-shaped fixture) | L166-167, L254 | 1 | `show` honors TOB_SEATS (finds the seat, unlike `list`), then refuses the binding: `seat qwen is incomplete: runtime, model, provider and harness are all required to bind a harness run` — Finding 2: README's documented seat shape (L166-167) omits `runtime`, which the binary requires **at HEAD too** (`Sources/TobKit/SeatsConfig.swift:39`; the struct doc at L53-58 lists "the agent runtime it runs on" as part of the seat) |
| `tob omlx usage` (scratch HOME, no key) | L259 | 1 | `oMLX returned HTTP 401: {"detail":"Admin authentication required"}` — needs the oMLX key under HOME (R8, unchanged) |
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
- `tob update [--force]` (L263): network + installs into `~/.local/bin`. The
  hint's presence is itself the evidence 0.7.0 exists; not run.
- Install/build lines (L59-63, L69-71, L79): verified read-only instead —
  repo URL live (`git ls-remote` exit 0), `scripts/install.sh` HTTP 200
  (headers only), `fledge` 1.8.1 present.

## Findings (ranked)

1. **MEDIUM — the installed 0.6.0 binary predates HEAD (q-21), and README
   documents HEAD's behavior.** Sixth consecutive re-check with this. Binary
   mtime 2026-12-13 18:25; q-21 (8f198cf9) landed 2026-12-14 09:04 and changed
   README + four source files; nothing in `Sources/` or `README.md` has moved
   since. All four documented behaviors diverge on the installed binary, each
   re-reproduced in scratch today: (a) `tob vault sync` after the documented
   `tob vault init` exits 1, `fatal: not a git repository`, `agents/.git`
   absent (README L214; fix q-21-3, `Vault.ensureGitRepo`); (b) `tob seat
   list` ignores `TOB_SEATS` while `seat show` honors it (README L164-165's
   "the `TOB_SEATS` environment variable overrides it"; fix q-21-1,
   `SeatsConfig.swift`); (c) `tob daemon status` glues JOB/SEAT/state columns
   on long names — tonight's own job row reads
   `night-readme-recheckqwen4 … running since 2026-12-20T07:30:20Zrunning`
   (README L369; fix q-21-4, `Daemon.swift` `statusTable`); (d) `tob up
   status` on an unreadable seats file leaks the raw
   `TobKit.DaemonError error 0` instead of a plain message (README L262/L370;
   fix q-21-2) — re-tested today for the first time since #6. README needs no
   change for (a)-(d) — the artifact is stale. **Fix:** rebuild and
   `fledge run install` from HEAD; and make staleness visible — `tob
   --version` prints the same `0.6.0` before and after q-21 (and now also
   alongside a 0.7.0 release hint), so no stranger (or checker) can tell which
   build is installed; embed the build commit or date.
2. **MINOR — README's documented seat shape omits `runtime`, which the binary
   requires to bind.** README L166-167: "one `[seats.<name>]` table per
   character seat with `harness`, `template`, `model`, `provider` and the
   optional `role`". A fixture written to exactly that shape is refused by
   `tob seat show`: "seat qwen is incomplete: **runtime**, model, provider and
   harness are all required to bind a harness run" (reproduced today), and
   HEAD still requires the field — `Sources/TobKit/SeatsConfig.swift:39`, and
   the struct doc there (L53-58) lists "the agent runtime it runs on" as part
   of the seat — so this is a HEAD doc gap, not stale-binary noise. Every real
   seat carries `runtime: pi`. A stranger following the README cannot produce
   a bindable seat; the refusal at least names the missing field (TOB-6 holds).
   **Fix:** add `runtime` to the shape sentence at README L166-167.
3. **MINOR — `tob doctor` (L209) and `tob status` (L208) exit 1 on this
   machine.** Doctor: `chough status` reports six open sessions with no active
   pointer (the same ids as re-checks #4–#7, including the doubled date
   prefixes). Status adds sibling-project specsync failures (`_tob-ar`,
   `leif-notes`, `tob-comfy-image-glm`, `CorvidLabs`) plus this repo's own
   chough-status failure. Machine/repo-state drift, honestly propagated.
   **Fix:** `chough session use <id>` for the session in force or
   close/archive the stale ones; fix the sibling projects' specsync state.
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
6. **INFO (new) — a `TOB_SEATS` override whose file is *named* `seats.toml`
   is refused by the XP/ledger path but parsed by `seat show`.** Reproduced
   today: with `TOB_SEATS=…/seats.toml` (roster valid), `tob --as qwen quest
   log` writes the quest line but records no XP — `usage xp: not recorded (the
   seats file moved from seats.toml to tob.toml: …)` (basename rule at
   `Sources/TobKit/SeatsConfig.swift:45`, still at HEAD) — while `tob seat
   show` parses the same basename and proceeds to the next validation. README
   L164-165 presents `TOB_SEATS` as a plain override ("tests and local runs
   pin it to a temp file") without noting the basename constraint, and the
   docs themselves call `tob.toml` "the seats file", so a stranger (or harness)
   naming a fixture `seats.toml` is a likely mistake. Impact is bounded: XP is
   display-only, the command still succeeds, and the message names the fix.
   **Fix:** document the basename requirement at L164-165, or accept an
   explicit `TOB_SEATS` override regardless of basename.
7. **INFO — R6 unchanged:** `tob vault new inbox "…"` (L213) accepts the
   placeholder literally and writes `2026-12-20-.md` (empty slug); `tob quest
   new` rejects an empty goal, vault does not. **Fix:** reject empty/placeholder
   titles or mark the ellipsis as a placeholder.
8. **INFO — R8 unchanged:** `tob omlx usage` (L259) exits 1 with
   `HTTP 401: Admin authentication required` under a scratch HOME (no oMLX
   key); the Setup table lists a "needs" for `tob omlx status` but not for
   `omlx usage`. **Fix:** add the row, or make the 401 name the missing key.
9. **INFO (machine drift) — `tob providers test omlx` exits 1** because
   `~/.config/tob/providers.toml` still lists retired `flint-oQ4e`, absent from
   the server's `/models`. **Eighth** consecutive re-check with this.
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
    `TOB_*` variable, so the scratch run reported the real daemon/keepalive/
    dashboard state (and real seats `glm, qwen, bonsai`) while the jobs line
    correctly read the scratch config. Read-only w.r.t. files; no launchctl
    change was made (`TOB_LAUNCHCTL_DRY_RUN=1` set, and neither verb
    installs). **Fix (optional):** honor a state-dir override, or say in docs
    that launchd-backed verbs read per-user state.
12. **INFO (pre-existing, flagged per instructions) — a whole-sentence
    SpecSync change id** remains in the repo history:
    `2026-12-14-the-tob-0-6-0-dogfood-closes-five-gaps-seat-list-honors-the-tob-seats-override-the-way-seat-show-does-tob-up-status`
    (`.specsync/archive/changes/`, 117 archive entries; `.specsync/changes/`
    itself is empty — no active change). Not from this re-check; future change
    ids should be short slugs.
13. **INFO (observation) — tob 0.7.0 has been published.** The daily update
    hint now prints on `tob --version` (absent in #7); it installs nothing,
    per README L263. It did not print on today's `tob status`/`tob doctor`
    runs (likely once-per-day throttle; first show was the `--version` call).
    No README action; the stale-binary finding (1) now has a second reason to
    rebuild — 0.7.0 exists upstream of this checkout.

Flags swept per the review brief: **trailing newlines** — all untracked journal
notes (2026-12-15 through 2026-12-19, plus this one) end with `0a`; two
**tracked** 2026-12-12 notes lack one —
`knowledge/journal/2026-12-12-specsync-6-4-2-added-delta-refuses-to-re-verify-after-materialize.md`
and
`knowledge/journal/2026-12-12-specsync-delta-subheadings-must-be-level-4.md`
(pre-existing, committed that way; fix by appending a newline in a future
commit). **Whole-sentence change id** — Finding 12. **Session still at
intent** — `tob status` renders sibling `tob-quest-flint` at the intent stage
("No criteria are referenced yet"); whether code is committed there is outside
this read-only lane (separate checkout, not inspected), noted from the `tob
status` output alone. This repo itself has no active chough session pointer
(`tob context`: "no open chough session"; doctor: 6 open, no pointer).
**Recorded approvals** — none recorded, relayed or claimed by this pass; no
gate/record command was run. (The real vault's q-1 handoff log contains
historical, cited Leif approvals from 2026-12-06/2026-12-10 — pre-existing
quest data, untouched.) **Real-ledger writes** — none: every XP-bearing run
used the pinned scratch `TOB_LEDGER`, and no real-HOME XP run happened at all
today; the real ledger is unchanged at 82 lines / mtime 2026-12-16 10:52:08 /
head `4c3720ed…` before and after this pass.

## Verdict

**pass** — no example crashed, no secret reached output (`omlx status --json`,
`agent qwen4 status --json` grep-clean), and every documented subcommand exists
in the installed 0.6.0 binary. The README is accurate for HEAD; the headline
finding is operational — the installed binary is stale (pre-q-21), so four
documented behaviors (vault sync after init, seat list's TOB_SEATS, daemon
status columns, up status on unreadable config) diverge until a rebuild +
`fledge run install`, and 0.7.0 now exists upstream. The one genuine HEAD doc
defect is Finding 2 (the seat shape omits the `runtime` field the binary
requires — `Sources/TobKit/SeatsConfig.swift:39`) — a one-line README fix,
MINOR, not blocking. Remaining items are pre-existing repo-state/gate findings
and INFO-level nits.
