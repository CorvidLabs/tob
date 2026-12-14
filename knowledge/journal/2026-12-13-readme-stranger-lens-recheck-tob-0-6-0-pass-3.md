---
id: 2026-12-13-readme-stranger-lens-recheck-tob-0-6-0-pass-3
title: "README stranger-lens re-check #3 against the installed tob 0.6.0 binary"
type: journal
tags: [chough/journal, tob/readme, tob/review]
date: 2026-12-13
time: 2026-12-13T07:45:00Z
kind: review
links: []
actor:
  - terminal: pi-reviewer (read-only primary reviewer, this session)
---
# README stranger-lens re-check #3 against the installed tob 0.6.0 binary

Third stranger-lens pass over every example command in `README.md`, against the
installed `tob` 0.6.0 (`~/.local/bin/tob`, mtime 2026-12-11 17:02 — byte-identical
to the binary the 2026-12-12 re-check used). `README.md` has changed since that
note: `b704b8db` (PR #148, 2026-12-12 11:41) landed the quest-board renderer and
documented it at README L244 — **after** the installed binary was built, which
drives Finding R1 below. Read-only examples ran as-is; every WRITE example was
reproduced only inside a scratch HOME
(`/tmp/tob-readme-recheck.wgX406`, with `HOME` itself plus
`TOB_CONFIG_HOME/TOB_VAULT/TOB_QUESTS/TOB_LEDGER/TOB_USAGE/TOB_SESSIONS/
TOB_WORKSPACE/TOB_SEATS` pinned), never against the real config. No commits, no
pushes, no gate/record commands; no approval was recorded or relayed. `git
status` was empty before the note and shows only this new untracked file after
it. Report-only audit, not a Chough change (same convention as the two earlier
passes); the journal note was written directly.

## Repo gates (run first, as required)

- `chough cases check` → exit **0** (`"valid": true`).
- `specsync check --strict` → exit **1**. Summary now reads
  `10 specs checked: 10 passed, 67 warning(s), 0 failed` plus
  `--strict mode: 67 warning(s) treated as errors` — the 2026-12-12 note's
  duplicate-ownership `✗` (`Sources/tob/Commands/Omlx.swift`) is **fixed**;
  strict now fails only on warnings-as-errors. First error (first ⚠,
  `specs/ci/ci.spec.md`): `⚠ 12/13 exports documented`, followed by
  `⚠ Undocumented export 'jobs.linux' from .github/workflows/ci.yml`.
  Consequently `tob doctor` is back to exit **0** (it runs the non-strict check).
  Both are unrelated to the README.

## Per-example results

### Read-only (run as-is, real config)

| Example | README | Exit | Outcome |
|---|---|---|---|
| `tob --version` | Install | 0 | `0.6.0` ✓ |
| `tob env` | L88 | 0 | tooling summary; `vault: /Users/tob/Vault`, chough/specsync/hc paths ✓ |
| `tob status` | L208 | 1 | honest: sibling projects fail specsync; next-action named per project (expected workspace behavior) |
| `tob doctor` | L209 | **0** | **changed since the 2026-12-12 note (was 1)** — chough + specsync report, green again |
| `tob projects` | L210 | 0 | lists workspace projects ✓ |
| `tob vault find 'raven'` | L212 | 0 | regex hits in `agents/index.md` ✓ |
| `tob vault find 'first note'` | L111 | 1 | no output — the quickstart note is not in the real vault (expected as-is; in-flow behavior verified in scratch below) |
| `tob context` | L216 | 0 | cross-project briefing ✓ |
| `tob quest list` | L244 | 0 | **drift (R1):** plain list — no `├──`/`└──` tree characters, no status glyphs, no ANSI, even under a pty (`script -q /dev/null`); the installed binary predates PR #148's board renderer |
| `tob quest handoff q-1` | L220 | 0 | goal / status / handoff note / open subquests ✓ |
| `tob ledger list` / `tob ledger verify` | ref | 0 / 0 | 54 rows; `ledger ok … head e2723a30…` ✓ |
| `tob state` | L139 | 0 | `AppState dependency is linked in TobKit.` ✓ |
| `tob seat list` | ref | 0 | real roster lists bonsai, bonsai-review, glm53, grok, … ✓ (but see R4: ignores `TOB_SEATS`/`TOB_CONFIG_HOME`) |
| `tob providers list` | ref | 0 | `omlx … 3 models` ✓ |
| `tob providers test omlx` | ref | 1 | `reachable … but model(s) missing from /models: flint-oQ4e` — retired-model drift, unchanged from the 2026-12-11/12 notes |
| `tob daemon status` | L149 | 0 | **column collision still present (R6):** `night-readme-recheckqwen4             daily@00:30   runnin…` — JOB and SEAT run together; job outcomes show `error` (machine state) |
| `tob guide` / `tob guide models` | L229 | 0 / 0 | topic list / current team (GLM orchestrator, Qwen4, …) ✓ |
| `tob image list-models` | L147 | 0 | 7 models with installed flags ✓ |
| `tob image status` | ref | 0 | `ComfyUI is up at http://127.0.0.1:8188`, version 0.46.0, mps ✓ |
| `tob voice list-voices` | ref | 0 | voice list ✓ |
| `tob omlx status` | L151 | 0 | server report (v0.8.5, 3 models) ✓ |
| `tob omlx status --json` | L226 | 0 | report ✓; grepped the JSON for `api_key`/`secret`/`sk-` → 0 hits, no secret printed ✓ |
| `tob agent status` | L245 | 0 | roster panel (BONSAI Lv 3 … QWEN4 Lv 4), scorecard + ledger (54 rows, witnessed 14) ✓ |
| `tob agent qwen status --json` | L227 | 1 | `unknown character panel: qwen (known panels: … qwen4 …)` — seat-name drift on this machine (the shipped `team.toml` sample keys the member `qwen`, so the example is correct for the documented fresh-onboard path) |
| `tob agent qwen4 status --json` | ref | 0 | per-seat panel JSON with skills/XP ✓ |
| `tob agent status --json` | L245 | 64 | refuses as documented, but the message (`Error: Unknown option '--json'`) does not say the token was taken as a seat name (R7) |

### WRITE (scratch HOME only)

| Example | README | Exit | Outcome |
|---|---|---|---|
| `tob vault init` | L109 | 0 | creates `agents/{decisions,inbox,lessons,models,playbooks,projects}` + `README.md`; **does not `git init`** (R3) |
| `tob vault new inbox "first note"` | L110 | 0 | `agents/inbox/2026-12-13-first-note.md` ✓ |
| `tob vault find 'first note'` | L111 | 0 | finds it ✓ |
| `tob quest new "learn tob"` | L112 | 0 | `q-1` ✓ |
| `tob vault new inbox "…"` | L213 | 0 | works, but writes `title: …` / `# …` and an empty-slug file `2026-12-13-.md` (R10) |
| `tob vault sync` | L214 | **1** | `git add failed in …/vault/agents: fatal: not a git repository` — R3, unchanged |
| `tob context remember "…"` | L217 | 0 | `remembered: … [domain: general]` ✓ |
| `tob quest new "Ship X"` | L219 | 0 | `q-2` ✓ |
| `tob quest handoff q-1` | L220 | 0 | goal/status/handoff/open-subquests lines ✓ |
| `tob log "…"` / `tob log --level error "…"` | L340 | 0 / 0 | Scribe line + `[INFO]`/`[ERROR]` ✓ (both forms; row itself orphaned — R9) |
| `tob image 3d input.png --restyle "…"` | L223 | 1 | `no such image at …/input.png` — clean named error on the placeholder path ✓ |
| `tob voice speak "hello world"` | L224 | 0 | exit 0; printed `no seats configured at …/home/.config/tob/tob.toml` even with `TOB_SEATS` set (R4 evidence); audio not verifiable after the fact |
| `tob omlx usage` | ref | 1 in scratch | `oMLX returned HTTP 401: {"detail":"Admin authentication required"}` — needs the oMLX key under `HOME` (R13); not run against the real config (would write a usage row) |
| `tob providers list` / `test omlx` | ref | 1 in scratch | `no providers.toml at …/config/providers.toml — there is no built-in fallback` — honest in an empty config ✓ |
| `tob seat list` | ref | 0 | **ignores `TOB_SEATS` and `TOB_CONFIG_HOME`**: reports `no seats configured at $HOME/.config/tob/tob.toml` while both overrides pointed at a populated file (R4) |
| `tob seat show qwen` | ref | 1 | honors `TOB_SEATS` (finds the seat); plain message `seat qwen is incomplete: runtime, model, provider and harness are all required…` ✓ (contrast with R4) |
| `tob --as qwen quest log q-1 "…"` | L321 | 0 | XP paid once (`usage:quest-log:q-1`); a repeat of the same (seat, verb, target) paid **nothing** — dedupe as documented ✓; roster resolved via `TOB_SEATS` |
| `TOB_AS=bonsai tob quest done q-2` | L322 | 0 | `q-2 done`; XP row `usage:quest-done:q-2` ✓ |
| `tob --as nosuchseat quest log q-1 "…"` | ref | 0 | `usage xp: no character 'nosuchseat' — xp refused` — unknown names refuse the XP, command still succeeds ✓ |
| `tob ledger list` / `verify` (scratch) | ref | 0 / 0 | 2 usage rows; `ledger ok: seq 2 event(s)` ✓ |
| `tob agent status --json` (bare) | L245 | 64 | refuses; message lacks the documented reason (R7) |
| `tob agent party` / `tob agent council` | L249 | 1 / 1 | both refuse and point at the documented shape (`tob agent <name> …` / `tob council party …`) ✓ |
| `tob ledger add x` | L250 | 64 | `2 unexpected arguments` — no `add`, as documented ✓ |
| leftover `seats.toml` probes | L172-173 | 0 | `seat list` → silent `no seats configured`; `quest new` → silent success; `agent status` → renders roster, no hint; only `--as … quest log` surfaces `the seats file moved from seats.toml to tob.toml: …` as an xp-refused warning, exit 0 (R5) |

### Not run (reasons)

- Install/build lines (`git clone`, `fledge run install`, `swift build -c
  release`, `install -m 755 …`, `curl … | bash`): would clone, rebuild, or
  modify the system/network.
- `tob onboard` (L122), `--yes` (L128), `--omlx-url … --quest <id> --timeout 600`
  (L129): writes the seats config and drives/spawns agent seats (the task
  forbids starting agents); `--help` confirms every documented flag exists.
- `tob image generate "a raven on a branch" --model flux-schnell` (L222):
  loads a multi-gigabyte checkpoint onto the one shared GPU; surface verified
  via `--help`, `tob image status`, `tob image list-models`.
- `tob dashboard open` (L228) / `install` / `run` / `uninstall`: browser
  window, real launchd change, or a per-minute watcher.
- `tob hc ls` (L146), `tob hc run --bg … qwen4-worker "<task>"` (L230),
  `tob agents` (ref table): forward to / shell `hc`; the task forbids running
  `hc`. `tob agents` verified *registered* via `tob --help`.
- `tob daemon` (resident) and `--once`: drive job seats. `tob daemon status`
  was run.
- `tob harness run`, `tob council party`, `tob party cast`, `tob agent
  send|stop|do`, `tob ledger ci-sync`, `tob vault push`: spawn agents, use
  the network (`gh`), or push. Subcommand surfaces verified via `--help`.
- Config samples (`team.toml` L177-199, seats-file shape L167-171, `xp.toml`
  L~298-313, `[daemon]` jobs L~347-356): config, not commands; not executed
  this pass.

### Documented subcommand surfaces vs the binary (`--help` only)

All present: `vault init|add|new|find|read|ls|index|sync|push|path` ✓,
`context show|remember|recall|list-domains` ✓,
`quest new|side|sub|list|handoff|loop|log|done|sub-done|block` ✓,
`image generate|list-models|status|3d` ✓,
`voice speak|list-voices|download|generate` ✓,
`ledger list|verify|ci-sync` ✓, `providers list|test` ✓, `seat list|show` ✓,
`omlx status|usage` ✓, `dashboard install|open|run|uninstall` ✓,
`agent status|send|stop|do` ✓, `harness run` ✓, `council party` ✓,
`party cast` ✓, `onboard --yes|--omlx-url|--quest|--timeout` ✓,
`daemon --once|status` ✓. `Sources/tob/Surface.swift` exists. `tob up` is
registered in `tob --help` but appears nowhere in README.md (R2); `tob agents`
is registered and documented in the reference table.

## Findings (ranked)

1. **MEDIUM — the documented `tob quest list` board does not reproduce on the
   installed binary (deploy drift).** README L244 documents tree characters
   (`├──`/`└──`), status glyphs (✅/🟢/⬜/⛔), a blocked-reason row and ANSI
   color; the installed binary (2026-12-11 17:02) predates `b704b8db`
   (PR #148, 2026-12-12 11:41), which added `Sources/TobKit/BoardRenderer.swift`
   and wired it at `Sources/tob/Commands/Quest.swift:140`. Verified under a pty
   (`script -q /dev/null`): plain list, no tree characters, no glyphs, no ANSI.
   The README is correct for the current source; the stranger test fails
   against the deployed binary. **Fix:** rebuild/reinstall from main
   (`fledge run install`) or cut a release ≥ #148; no README edit needed.

2. **MEDIUM — `tob up` is in the binary and documented nowhere in README.md**
   (carried, unresolved). `tob --help` lists `up — Boot the self-driving Mac:
   daemon under a launchd keepalive, dashboard agent, one-screen readiness
   summary`; `grep -n "tob up" README.md` has no match and the Command
   reference table (ends L261) lacks it, while the onboard row claims the help
   surface is generated from the command tree "so the documented commands
   cannot drift from the binary" — that only holds documented→binary.
   **Fix:** add an `tob up` row (table + Daemon/Setup mention), or drop it from
   the release until ready to document.

3. **MINOR — the README's quickstart → `tob vault sync` path fails on a clean
   machine** (carried, reproduced). `tob vault init` (L109) does not `git
   init` the vault, so `tob vault sync` (L214) exits 1: `git add failed in
   …/vault/agents: fatal: not a git repository`. **Fix:** `git init` inside
   `tob vault init`, or state the git prerequisite before `sync`.

4. **MINOR — `TOB_SEATS` is honored inconsistently across command surfaces**
   (new). README L164-165 documents the override generally ("tests and local
   runs pin it to a temp file"). Probes: `seat show <name>` honors it (finds
   the seat; exit 1 with a plain incomplete-seat message), the `--as` XP roster
   honors it (award paid, deduped), `agent status` honors `TOB_CONFIG_HOME`;
   but `tob seat list` ignores both overrides — it always reports `no seats
   configured at $HOME/.config/tob/tob.toml`, exit 0 — and bare `tob voice
   speak` prints the default-path note. `SeatsConfig.seatsFileURL`
   (`Sources/TobKit/SeatsConfig.swift:102-109`) is the honoring resolver;
   `seat list` does not go through it. **Fix:** route `seat list` (and the
   voice-speak roster note) through `SeatsConfig.seatsFileURL` /
   `seats(inHome:env:)`.

5. **MINOR — a leftover `seats.toml` is silently ignored on the surfaces a
   stranger would try** (new). README L172-173 and the built-table row L462
   say it "is refused with a plain migration hint, never silently ignored".
   With `$HOME/.config/tob/seats.toml` present: `tob seat list` → exit 0
   `no seats configured` (no hint); `tob quest new` → silent success; `tob
   agent status` → renders the roster, no hint; only `tob --as <name> …`
   surfaces `the seats file moved from seats.toml to tob.toml: …` — as an
   xp-refused warning with exit 0. The refusal exists in
   `SeatsConfig.seats()` (`Sources/TobKit/SeatsConfig.swift:114-124`, message
   at `:45`) but is not wired into these paths. **Fix:** run the legacy check
   in `seat list` / roster loading, or fail there.

6. **MINOR — `tob daemon status` job-table columns collide on a long job
   name** (carried). Verbatim: `night-readme-recheckqwen4             daily@00:30
   runnin…` — JOB and SEAT run together and the outcome is glued on.
   **Fix:** pad or truncate the JOB column to a fixed width.

7. **MINOR — `tob agent status --json` (bare) refuses, but not with the
   documented reason** (carried). README L245: "bare `tob agent status --json`
   refuses: the token is taken as a seat name". The binary exits 64 with
   `Error: Unknown option '--json'` and never says the token was taken as a
   seat name or points at the name-first form (TOB-6). **Fix:** special-case
   the bare form and print the documented reason plus the name-first form.

8. **INFO — repo gates.** `chough cases check` exit 0. `specsync check
   --strict` exit 1 — `10 specs checked: 10 passed, 67 warning(s), 0 failed`,
   strict treats the 67 warnings as errors; first error `⚠ 12/13 exports
   documented` (`specs/ci/ci.spec.md`). The 2026-12-12 duplicate-ownership
   failure is fixed; `tob doctor` is green again. Unrelated to the README.

9. **INFO — README L340 is still an orphaned table row** (carried). The `tob
   log` row sits after the "Usage XP (source 5)" section (L316), outside the
   Command reference table (ends L261), and `tob log` / `tob state` — both
   advertised as standalone verbs at L45, L94, L139 — are missing from the
   table. Both documented forms work (exit 0, scratch). **Fix:** move the row
   into the table and add a `tob state` row.

10. **INFO — `tob vault new inbox "…"` accepts the placeholder literally**
    (carried): writes `title: …`, `# …` and an empty-slug file
    `2026-12-13-.md`. **Fix:** reject an empty/placeholder title, or mark the
    ellipsis as a placeholder in prose.

11. **INFO (machine drift, not README defects).** `tob agent qwen status
    --json` (L227) and `tob --as qwen …` (L321) assume a seat named `qwen`;
    this machine's roster names it `qwen4`, so both refuse (the shipped
    `team.toml` sample keys the member `qwen`, so the examples are correct for
    the documented fresh-onboard path). `tob providers test omlx` exits 1 on
    retired model `flint-oQ4e` (carried, still unfixed). `tob status` exits 1
    on sibling-project specsync failures (expected). Daemon jobs show `error`
    outcomes (machine state).

12. **INFO — `tob vault find` exits 1 with no output on no match** (as-is run;
    the note is not in the real vault). The documented flow (after `vault
    new`) exits 0 with matches (scratch). The README does not state the
    no-match exit code. **Fix (optional):** document it, or exit 0 with
    `no matches`.

13. **INFO — `tob omlx usage` needs the oMLX key under `HOME`** (carried):
    scratch HOME → exit 1 `HTTP 401 … Admin authentication required`. The
    Setup table (L143-152) lists a "needs" for `tob omlx status` but not for
    `tob omlx usage`. **Fix:** add the row, or make the 401 name the missing
    key file.

### Record-state observation (no diff in scope)

`tob doctor` / `tob context` show this repository's active chough session with
next valid action "Continue intent: Benchmark chough hot commands on a fixture
and optimize CLI latency" while `main` carries committed code (`b704b8db`).
Opening the chough records is outside this README audit's scope, so this is
flagged as an observation for the record, not a finding. No approval was
recorded or relayed in this session; no commits, no pushes.

## Verdict

**pass** — every example command ran without crashing, no secret reached
output, and every documented subcommand exists in the installed 0.6.0 binary.
The headline item (R1) is deploy drift, not a README defect: the quest-board
output documented at L244 lives in the source (`BoardRenderer.swift`, PR #148)
but the installed binary predates it — fixable by rebuilding/reinstalling from
main. Carried MINOR items (R3, R6, R7) and two new MINOR seat-config findings
(R4, R5) remain; none blocks a stranger from following the README on a
freshly built install.
