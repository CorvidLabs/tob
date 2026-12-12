---
id: 2026-12-12-readme-stranger-lens-recheck-tob-0-6-0
title: "README stranger-lens re-check #2 against the installed tob 0.6.0 binary"
type: journal
tags: [chough/journal, tob/readme, tob/review]
date: 2026-12-12
time: 2026-12-12T07:36:00Z
kind: review
links: []
actor:
  - terminal: pi-reviewer (read-only primary reviewer, this session)
---
# README stranger-lens re-check #2 against the installed tob 0.6.0 binary

Second stranger-lens pass over every example command in `README.md`, against the
installed `tob` 0.6.0 (`~/.local/bin/tob`, rebuilt 2026-12-11 17:02 — newer than
the 2026-12-11 re-check's binary, which is why Finding R1 below is resolved).
Read-only examples ran as-is; every WRITE example was reproduced only inside a
scratch HOME (`/tmp/tob-readme-recheck.sM3zPN`, with `HOME` itself plus
`TOB_CONFIG_HOME/TOB_VAULT/TOB_QUESTS/TOB_LEDGER/TOB_USAGE/TOB_SESSIONS/
TOB_WORKSPACE/TOB_SEATS` pinned), never against the real config. No commits, no
pushes, no gate/record commands. `git status` was empty before the note and shows
only this new untracked file after it.

This is a **report-only audit**, not a Chough change. Following the convention the
two earlier read-only audits set
(`knowledge/journal/2026-12-11-readme-stranger-lens-recheck-tob-0-6-0.md`,
`knowledge/journal/2026-12-11-dogfood-tob-scratch-home-e2e.md`): the journal note
was written directly; no session was created; no gate/record commands.

## Repo gates (run first, as required)

- `chough cases check` → exit **0** (`"valid": true`, 51 cases listed).
- `specsync check --strict` → exit **1**. First error:
  `✗ Source file has duplicate spec ownership: Sources/tob/Commands/Omlx.swift
  (also mapped by specs/omlx/omlx.spec.md)`. Summary: `10 specs checked: 8 passed,
  67 warning(s), 2 failed`. Pre-existing; unrelated to the README.

## Per-example results

### Read-only (run as-is, real config)

| Example | README | Exit | Outcome |
|---|---|---|---|
| `tob --version` | L60 | 0 | `0.6.0` ✓ |
| `tob env` | L85 | 0 | tooling summary; `vault: /Users/tob/Vault` ✓ |
| `tob projects` | L206 | 0 | lists workspace projects ✓ |
| `tob status` | L204 | 1 | honest: 4 sibling projects fail `specsync check` (leif-notes, tob-comfy-image-glm, _tob, CorvidLabs) |
| `tob doctor` | L205 | **1** | **changed since the 2026-12-11 note (was 0)** — `✗ specsync check failed in /Users/tob/Development/_tob (exit 1)`, from the duplicate-ownership error above |
| `tob state` | ref | 0 | ✓ |
| `tob vault ls` | ref | 0 | ✓ |
| `tob vault find 'raven'` | L208 | 0 | regex search ✓ |
| `tob context` | L212 | 0 | briefing ✓ |
| `tob quest list` | ref | 0 | ✓ |
| `tob quest handoff q-1` | L216 | 0 | goal/status/handoff lines ✓ |
| `tob ledger list` / `tob ledger verify` | ref | 0 / 0 | 49 rows, `ledger ok … head d2e21ffc…` ✓ |
| `tob seat list` | ref | 0 | 7 seats ✓ |
| `tob providers list` | ref | 0 | ✓ |
| `tob providers test omlx` | ref | **1** | `reachable … but model(s) missing from /models: flint-oQ4e` — same stale-provider drift as the 2026-12-11 note, still unfixed |
| `tob daemon status` | L145 | 0 | **column collision still present** (Finding R3) |
| `tob guide` / `tob guide models` | L225 | 0 / 0 | ✓ |
| `tob image list-models` | L143 | 0 | 7 models ✓ |
| `tob image status` | ref | 0 | `ComfyUI is up at http://127.0.0.1:8188` ✓ |
| `tob voice list-voices` | ref | 0 | ✓ |
| `tob omlx status --json` | L222 | 0 | report ✓; grepped the JSON for `api_key`/`secret`/`sk-` → 0 hits, no secret printed ✓ |
| `tob agent status` | ref | 0 | roster panel, `hash chain verified`, `unverified until evidence is cross-checked` ✓ |
| `tob agent qwen4 status` | ref | 0 | per-seat panel, four XP source bars ✓ |
| `tob agent qwen status --json` | L223 | **1** | `unknown character panel: qwen (known panels: … qwen4 …)` — seat-name drift, see R5 |
| `tob agent status --json` | L241 | **64** | refuses as documented, but the message does not say why (Finding R4) |
| `tob agents` | L243 | (not run) | **now registered** — appears in `tob --help`; resolves the 2026-12-11 Finding R1. Not executed because it shells `hc ls` |

### WRITE (scratch HOME only)

| Example | README | Exit | Outcome |
|---|---|---|---|
| `tob vault init` | L105 | 0 | creates `agents/{decisions,inbox,lessons,models,playbooks,projects}` + `README.md`; **does not `git init`** (R2) |
| `tob vault new inbox "first note"` | L106 | 0 | `agents/inbox/2026-12-12-first-note.md` ✓ |
| `tob vault find 'first note'` | L107 | 0 | finds it ✓ |
| `tob quest new "learn tob"` | L108 | 0 | `q-1` ✓ |
| `tob vault new inbox "…"` | L209 | 0 | works, but writes `title: …` / `# …` and an empty slug: `2026-12-12-.md` (R6) |
| `tob vault sync` | L210 | **1** | `git add failed in …/vault/agents: fatal: not a git repository` — R2, unchanged |
| `tob vault index` | ref | 0 | `wrote …/agents/index.md` ✓ |
| `tob context remember "…"` | L213 | 0 | `remembered: … [domain: general]` ✓ |
| `tob quest new "Ship X"` | L215 | 0 | `q-2` ✓ |
| `tob --as qwen quest log q-1 "…"` | L319 | 0 | quest log written; `usage xp: no character 'qwen' — xp refused` (scratch has no roster) |
| `TOB_AS=bonsai tob quest done q-1` | L320 | 0 | `q-1 done`; `usage xp: no character 'bonsai' — xp refused` |
| `tob log "…"` / `tob log --level error "…"` | L338 | 0 / 0 | Scribe line + `[INFO]`/`[ERROR]` ✓ — both forms the orphaned row documents |
| `tob image 3d input.png --restyle "…"` | L219 | 1 | `no such image at /Users/tob/Development/_tob/input.png` — clean named error on the placeholder path ✓ |
| `tob voice speak "hello world"` | L220 | 0 | spoke ✓ |
| `tob omlx usage` | L255 | 1 in scratch / **0 with the real config** | scratch: `oMLX returned HTTP 401: {"detail":"Admin authentication required"}` (no `~/.omlx` key under the scratch HOME). Real config with only `TOB_USAGE` pinned: exit 0, `wrote 3 row(s) to …/daily.jsonl` ✓ (R7) |
| `tob providers test omlx` | ref | 1 in scratch | `no providers.toml at …/config/providers.toml — there is no built-in fallback` — honest in an empty config; exit 1 on the real config too, for the `flint-oQ4e` reason above |

### Not run (reasons)

- `tob image generate "a raven on a branch" --model flux-schnell` (L218): flux-schnell
  is `installed: yes` (~10-12 GB), so this loads a multi-gigabyte checkpoint onto the
  one shared GPU while a live daemon job is driving a seat. Surface verified via
  `--help` and `tob image status`/`list-models`; generation itself not exercised.
- `tob onboard` (L118, L124-125): `--help` confirms the documented flags
  `--yes`, `--omlx-url`, `--quest`, `--timeout` (default 600) exactly. Full run not
  executed — it writes the seats config and drives/spawns agent seats.
- `tob dashboard open` (L224) / `install` / `run` / `uninstall`: `open` opens a
  browser, `run` is a per-minute watcher, `install` makes a real launchctl change.
- `tob hc run --bg --name w-1 … qwen4-worker "<task>"` (L226), `tob hc ls` (L142),
  `tob agents` (L243): forward to / shell `hc`; the task forbids running `hc` and
  forbids starting agents. `tob agents` was verified as *registered* via `--help`.
- `tob daemon` (resident) and `--once`, `tob up`: resident loop / launchd keepalive /
  drive job seats. `tob daemon status` was run.
- `tob harness run`, `tob council party`, `tob party cast`, `tob agent send|stop|do`,
  `tob ledger ci-sync`, `tob vault push`: spawn agents, use the network (`gh`), or
  push. Subcommand surfaces verified via `--help`.
- Install/build lines (`fledge run install`, `swift build -c release`, `install -m
  755 …`, `curl … | bash`): would modify the system, rebuild, or hit the network.

### Documented subcommand surfaces vs the binary (`--help` only)

All match: `vault init|add|new|find|read|ls|index|sync|push|path` ✓,
`context show|remember|recall|list-domains` ✓,
`quest new|side|sub|list|handoff|loop|log|done|sub-done|block` ✓,
`image generate|list-models|status|3d` ✓,
`voice speak|list-voices|download|generate` ✓,
`ledger list|verify|ci-sync` ✓, `providers list|test` ✓, `seat list|show` ✓,
`omlx status|usage` ✓, `dashboard install|open|run|uninstall` ✓,
`agent status|send|stop|do` ✓, `harness run` ✓, `council party` ✓, `party cast` ✓.
`Sources/tob/Surface.swift` (cited at README L237) exists.

## Findings (ranked)

1. **MEDIUM — `tob up` is in the binary and documented nowhere in README.md.**
   `tob --help` lists `up — Boot the self-driving Mac: daemon under a launchd
   keepalive, dashboard agent, one-screen readiness summary`, but
   `grep -n "tob up" README.md` has no match, and it is absent from the Command
   reference table (README L231-258). README L237 claims the help surface is
   generated from the registered command tree "so the documented commands cannot
   drift from the binary" — that only holds documented→binary; binary→documented has
   drifted. **Fix:** add an `tob up` row to the Command reference table and a short
   Daemon/Setup mention, or drop it from the release until it is ready to document.

2. **MINOR — the README's quickstart → `tob vault sync` path fails on a clean
   machine.** `tob vault init` (L105) does not `git init` the vault, so the
   documented `init → new → find` vault followed by `tob vault sync` (L210) exits 1:
   `git add failed in …/vault/agents: fatal: not a git repository`. Unchanged from
   the 2026-12-11 note. **Fix:** `git init` inside `tob vault init`, or state the git
   prerequisite before `sync`.

3. **MINOR — `tob daemon status` job-table columns collide on a long job name**
   (README L145 points here). Observed verbatim:
   `night-readme-recheckqwen4             daily@00:30   running since 2026-12-12T07:30:24Zrunning`
   — JOB and SEAT run together and the trailing `running` is glued on. Unchanged from
   the 2026-12-11 note. **Fix:** pad or truncate the JOB column to a fixed width.

4. **MINOR — `tob agent status --json` refuses, but not with the documented reason.**
   README L241 says the bare form "refuses: the token is taken as a seat name". The
   binary exits 64 with `Error: Unknown option '--json'` / `Usage: tob agent
   [<seat-name>] [--panel <panel>] <subcommand>` — it never says the token was taken
   as a seat name, and does not point at `tob agent <seat> status --json`. TOB-6 asks
   for a plain message that says what to do next. **Fix:** special-case the bare form
   and print the documented reason plus the name-first form.

5. **MINOR — `tob doctor` (L205) now exits 1 on this repository**, where the
   2026-12-11 note recorded 0. Cause is outside the README:
   `specsync check --strict` fails with
   `✗ Source file has duplicate spec ownership: Sources/tob/Commands/Omlx.swift (also
   mapped by specs/omlx/omlx.spec.md)`. `tob doctor` propagates it honestly, with a
   next-action line. **Fix:** drop the duplicate source mapping from one of the two
   specs; `chough cases check` is green (exit 0), so only SpecSync is affected.

6. **INFO — README L338 is an orphaned table row that breaks the Command reference
   table.** `| \`tob log [--level <level>] <message>\` | Emit a Scribe log line |` sits
   after the "Usage XP (source 5)" bullet list (L336-337) instead of inside the table
   that ends at L258, so it renders as literal pipes in the XP section and `tob log`
   is missing from the reference table — even though L43-44 and L90-91 advertise
   `tob log` as a standalone verb. Both documented forms work (exit 0).
   **Fix:** move the row up into the table after the `tob state` row (L258).

7. **INFO — `tob omlx usage` (L255) needs the oMLX key under `HOME`.** In the scratch
   HOME it exits 1 with `oMLX returned HTTP 401: {"detail":"Admin authentication
   required"}`; with the real config (only `TOB_USAGE` pinned) it exits 0 and writes 3
   rows. The Setup table (L137-148) lists a "needs" for `tob omlx status` but not for
   `tob omlx usage`. **Fix:** add the row, or make the 401 message name the missing
   key file.

8. **INFO — `tob vault new inbox "…"` (L209) accepts the placeholder literally** and
   writes `title: …`, `# …` and an empty-slug filename `2026-12-12-.md`. `tob quest
   new` rejects an empty goal (TC-core-quest-new-empty-goal); vault does not.
   **Fix:** either reject an empty/placeholder title, or mark the ellipsis as a
   placeholder in prose.

9. **INFO (machine drift, not a README defect) — seat-name examples use `qwen`.**
   `tob agent qwen status --json` (L223) and `tob --as qwen …` (L319) assume a seat
   named `qwen`; this machine's roster names it `qwen4`, so both refuse. The shipped
   `team.toml` sample at L175-199 does key the member `qwen`, so the examples are
   correct for the documented fresh-`onboard` path.

10. **INFO (machine drift) — `tob providers test omlx` exits 1** because the local
    `providers.toml` still lists retired model `flint-oQ4e`, absent from the server's
    `/models`. Flint was retired 2026-12-06. Same as the 2026-12-11 note; still
    unfixed.

11. **INFO — `tob status` (L204) exits 1** on this machine because four sibling
    projects have failing specsync checks. Expected workspace-wide behavior, and the
    message names the next action per project.

## Verdict

**pass** — no example crashed, no secret reached output, and every documented
subcommand exists in the installed 0.6.0 binary. The 2026-12-11 blocking finding
(`tob agents` missing from the deployed binary) is **resolved** by the 2026-12-11
17:02 rebuild. One MEDIUM documentation gap (`tob up` undocumented), three MINOR
robustness/doc gaps, and four INFO items that are machine drift or expected behavior.
