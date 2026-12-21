---
id: 2026-12-15-dogfood-tob-scratch-home-e2e
title: "Dogfood pass: tob end-to-end in an isolated scratch HOME"
type: journal
tags: [chough/journal, tob/dogfood, tob/review]
date: 2026-12-15
time: 2026-12-15T09:10:00Z
kind: review
links: [2026-12-11-dogfood-tob-scratch-home-e2e]
actor:
  - terminal: worker (dogfood pass, report-only)
---
# Dogfood pass: tob end-to-end in an isolated scratch HOME

Read-only audit of the installed `tob` 0.6.0 (`~/.local/bin/tob`), run in an
isolated scratch HOME so no write touched the real config. Goal: prove tob works
end to end on a simple scratch project. Every command's exit code and any error
captured verbatim; failures recorded as findings; no code fixed; no retries
beyond the documented prerequisites. No commits, no pushes, no gate/record
commands.

## Chough / SpecSync state (checked first)

- `.chough/` exists → `chough next` was run before any edit.
- `chough next` exited **1** with no `Run:` line:

  ```
  Error: several open sessions (2026-12-06-2026-12-06-rune-party-b, 2026-12-09-2026-12-09-selfhosted-ci, 2026-12-10-2026-12-10-agent-unknown-seat, 2026-12-10-bootstrap-up-command, 2026-12-12-2026-12-12-tob19-cli-selfupdate, 2026-12-12-2026-12-12-tob20-morning-lessons) and no active pointer; run `chough session use <id>`
  ```

- No session was active (pointer is null). The open sessions belong to other
  changes, so none was picked, no session was created, no `stage advance`/`skip`
  was run, and no gate/record command was used. The current branch is
  `q21-dogfood`, whose session (`q-21-dogfood`) is archived and finished.
- This task is a **report-only audit** ("No commits, no pushes, no gate or
  record commands. Report-only."), not a Chough change. Following the repo's
  established convention for read-only audits (cf.
  `knowledge/journal/2026-12-11-dogfood-tob-scratch-home-e2e.md`): the journal
  note was written directly; no product files were touched.

## Scratch HOME setup

Temp dir `/tmp/tob-dogfood.1797325409` with every tob config path pinned to it:

- `TOB_CONFIG_HOME=/tmp/tob-dogfood.1797325409/config`
- `TOB_QUESTS=/tmp/tob-dogfood.1797325409/quests`
- `TOB_LEDGER=/tmp/tob-dogfood.1797325409/ledger`
- `TOB_VAULT=/tmp/tob-dogfood.1797325409/vault` (added for the same isolation
  reason — keeps `vault new` inside the scratch dir)
- `TOB_SEATS=/tmp/tob-dogfood.1797325409/tob.toml` (absent → empty roster)

All writes (quest, vault) landed in the scratch dir only (verified by listing
the scratch tree and the real `~/.config/tob/` mtimes). The real config was read
by the binary but never written.

## Command results

| # | Command | Exit | Outcome |
|---|---|---|---|
| 1 | `tob --help` | 0 | Lists all subcommands ✓ |
| 2 | `tob agent status` | 0 | Empty roster; message prints the **env-resolved** path (Finding 1 of the 2026-12-11 pass is fixed in this binary — see Findings 1) |
| 3 | `tob quest list` (before) | 0 | `no quests yet. Start one with: tob quest new "<goal>"` ✓ |
| 4 | `tob quest create "dogfood quest"` | 64 | No such subcommand — task named it "create"; the real command is `new` |
| 5 | `tob quest new "dogfood quest"` | 0 | Created `q-1` ✓ |
| 6 | `tob quest log q-1 "first log line for dogfood audit"` | 0 | Appended; output includes the `No handoff yet.` placeholder line (see Finding 3) |
| 7 | `tob quest list` (after) | 0 | `⬜ q-1  quest  waiting  dogfood quest` ✓ |
| 8 | `tob vault find "dogfood"` (before init) | 1 | No match — exit 1, no output (by design) |
| 9 | `tob vault new inbox "dogfood note"` (before init) | 1 | `vault new: no folder inbox in the vault` — needs `init` first |
| 10 | `tob vault init` | 0 | Creates vault layout (`agents/*`, `people/`, `README.md`) ✓ |
| 11 | `tob vault new inbox "dogfood note"` (after init) | 0 | Wrote `agents/inbox/2026-12-15-dogfood-note.md` ✓ |
| 12 | `tob vault find "dogfood"` (after) | 0 | Finds the note ✓ |
| 13 | `tob ledger list` | 0 | Empty ledger, no output ✓ |
| 14 | `tob omlx status --json` | 0 | Server ok, 3 models loaded; valid JSON; no secrets printed ✓ |
| 15 | `tob daemon status` | 1 | `daemon config not found` — no daemon config in scratch (expected) |
| 16 | `tob guide models` | 0 | Shows model orchestra (shipped default team) ✓ |
| 17 | `tob image list-models` | 0 | 7 models listed ✓ |
| 18 | `tob voice list-voices` | 0 | 187 lines, 185 unique — two duplicates from `/usr/bin/say` itself (see Finding 2) |

### Verbatim failures / non-zero exits

- `tob quest create "dogfood quest"` → exit **64**:
  ```
  Error: 2 unexpected arguments: 'create', 'dogfood quest'
  Usage: tob quest <subcommand>
    See 'tob quest --help' for more information.
  ```
- `tob vault new inbox "dogfood note"` (before init) → exit **1**:
  ```
  vault new: no folder inbox in the vault
  ```
- `tob vault find "dogfood"` (before init) → exit **1** (no output; by design for no match).
- `tob daemon status` → exit **1**:
  ```
  tob daemon status: daemon config not found: /tmp/tob-dogfood.1797325409/tob.toml (create it, or point TOB_SEATS at a file with a [daemon] table and [[daemon.jobs]] entries)
  ```

### Note on the task's command names

- The task named the quest-creation command `tob quest create`; the binary has
  no `create` subcommand — the actual command is `tob quest new`. `tob quest
  create` fails (exit 64); `tob quest new` works (exit 0).
- The task listed `tob vault find/new` but not `tob vault init`; on a fresh
  vault, `new` requires `init` first (it throws "no folder inbox in the vault"
  otherwise). I ran `init` as a prerequisite so `new` could be exercised.

## Findings (ranked)

1. **FIXED (vs 2026-12-11 pass) — `tob agent status` empty-roster message now
   honors the TOB_SEATS override.** The 2026-12-11 pass recorded a minor defect:
   the empty-roster message printed the hardcoded `~/.config/tob/tob.toml`
   instead of the env-resolved path. In this binary the message prints the
   env-resolved path:

   ```
   no seats configured at /tmp/tob-dogfood.1797325409/tob.toml — the one seats file
   (override with TOB_SEATS); no characters are configured, so no panel renders
   ```

   This matches the q-21 (2026-12-14) dogfood work ("seat list honors the
   TOB_SEATS/TOB_CONFIG_HOME override the way seat show does"); the session is
   archived as done. No action needed.

2. **INFO — `tob voice list-voices` shows two duplicate voices, but they come
   from `/usr/bin/say`, not tob.** The command is a raw pass-through of
   `say -v ?` (`Sources/tob/Commands/ImageVoice.swift`, `ListVoices.run` runs
   `/usr/bin/say -v ?` and prints the output verbatim). Diff of the two outputs
   shows the only difference is a trailing newline added by `print`:

   ```
   Daniel (English (UK)) en_GB    # Hello! My name is Daniel.
   Samantha (English (US)) en_US    # Hello! My name is Samantha.
   ```

   both appear twice in `/usr/bin/say -v ?` itself (186 lines, 184 unique).
   Not a tob defect. Cosmetic note: a user choosing a voice by name cannot
   distinguish the two entries, but that ambiguity exists at the OS level.

3. **INFO — `tob quest log` on a fresh quest bakes the "No handoff yet."
   placeholder into the handoff file.** `Quest.log` (`Sources/TobKit/Quest.swift`)
   uses `quest.handoffNote ?? "No handoff yet."` as the base content and writes
   it back, so the first log line lands in a file whose first line is the
   display placeholder:

   ```
   No handoff yet.
   - 2026-12-15T09:04:13Z · first log line for dogfood audit
   ```

   The placeholder is then visible in every later `quest log` output. Not
   pinned by tests (`testQuestLogAppendsHandoffLine` only checks the note line
   is present), and not a functional defect — a cosmetic question of whether the
   placeholder belongs in the persisted note. Left for a human to decide.

4. **INFO — `tob daemon status` exits 1 on a scratch home with no daemon config.**
   Expected for a fresh scratch project (no `[daemon]` table); the error message
   is clear and actionable. Not a defect.

5. **INFO — `tob guide models` is accurate about `team.toml`.** The guide's
   "roster: team.toml in the tob config directory" line was checked against
   source: the orchestra roster loads from `team.toml`
   (`Sources/TobKit/TeamRoster.swift`), which is a *different* file from the
   seats file `tob.toml` (`Sources/TobKit/SeatsConfig.swift`). The daemon error
   about `tob.toml` and the guide's `team.toml` refer to different files — no
   drift.

6. **INFO — `tob omlx status --json` is valid JSON with no secrets.** Parsed
   with Python: keys `cache`, `models`, `server`, `service`, `usage`; 3 models
   loaded, server status `ok`; no `api_key`/`secret` strings in the output.
   Note: the server reports context windows of 1,048,576 for
   GLM-5.3-Flash/Qwen4-35B-A3B and 262,144 for Ternary-Bonsai — the server is
   the source of truth for windows (house-rule "256K window" is an approximation).

## Verdict

**pass.** All listed commands work end to end in an isolated scratch HOME. The
only non-zero exits are expected: `tob quest create` (task naming; the real
command is `new`), `tob vault new`/`find` before `init` (prerequisite), and
`tob daemon status` (no daemon config in a fresh scratch home). No command
crashed and no secret was printed. The one genuine code observation is Finding
3 (the "No handoff yet." placeholder persists into the handoff file on the
first log); the duplicate voices are an OS-level property of `say`, and the
previous pass's `agent status` path finding is fixed in this binary.
