---
id: 2026-12-21-dogfood-tob-scratch-home-e2e
title: "Dogfood pass: tob end-to-end in an isolated scratch HOME"
type: journal
tags: [chough/journal, tob/dogfood, tob/review]
date: 2026-12-21
time: 2026-12-21T09:05:00Z
kind: review
links: [2026-12-20-dogfood-tob-scratch-home-e2e, 2026-12-19-dogfood-tob-scratch-home-e2e, 2026-12-18-dogfood-tob-scratch-home-e2e]
actor:
  - terminal: worker (dogfood pass, report-only)
---
# Dogfood pass: tob end-to-end in an isolated scratch HOME

Read-only audit of the installed `tob` (0.7.0, `~/.local/bin/tob`, built
2026-12-18 18:23), run in an isolated scratch HOME so no write touched the
real config. Goal: prove tob works end to end on a simple scratch project.
Every command's exit code and any error captured verbatim; failures recorded
as findings; no code fixed; no retries beyond the documented prerequisites.
No commits, no pushes, no gate/record commands.

## Chough / SpecSync state (checked first)

- `.chough/` exists → `chough next` was run before any edit.
- `chough next` exited **1** with no `Run:` line:

  ```
  Error: 6 open sessions and no active pointer (2026-12-06-2026-12-06-rune-party-b, 2026-12-09-2026-12-09-selfhosted-ci, 2026-12-10-2026-12-10-agent-unknown-seat, 2026-12-10-bootstrap-up-command, 2026-12-12-2026-12-12-tob19-cli-selfupdate, and 1 more (chough session list)); run `chough session use <id>` to resume one, `chough session new <key>` for new work, or `chough session close <id> --reason <why>` for one whose work landed elsewhere
  ```

- No session was active (pointer is null). The open sessions belong to other
  changes, so none was picked, no session was created, no `stage advance`/`skip`
  was run, and no gate/record command was used.
- This task is a **report-only audit** ("No commits, no pushes, no gate or
  record commands. Report-only."), not a Chough change. Following the repo's
  established convention for read-only audits (cf.
  `knowledge/journal/2026-12-20-dogfood-tob-scratch-home-e2e.md`): the journal
  note was written directly; no product files were touched.

## Scratch HOME setup

Temp dir `/tmp/tob-dogfood.1797843773-43774` with every tob config path pinned
into it:

- `TOB_CONFIG_HOME=/tmp/tob-dogfood.1797843773-43774/config`
- `TOB_QUESTS=/tmp/tob-dogfood.1797843773-43774/quests`
- `TOB_LEDGER=/tmp/tob-dogfood.1797843773-43774/ledger`
- `TOB_VAULT=/tmp/tob-dogfood.1797843773-43774/vault` (added for the same
  isolation reason — keeps `vault new` inside the scratch dir)
- `TOB_SEATS=/tmp/tob-dogfood.1797843773-43774/tob.toml` (absent → empty
  roster; also the daemon config source, so `daemon status` stays isolated)

All writes (quest, vault) landed in the scratch dir only (verified by listing
the scratch tree, below); the real homes were not written to by this pass
(verified: no files newer than the run start in `~/.config/tob`,
`~/.omlx`, or `~/.local/bin`).

## Command results

| # | Command | Exit | Outcome |
|---|---|---|---|
| 1 | `tob --help` | 0 | Lists all subcommands ✓ |
| 2 | `tob agent status` | 0 | Empty roster; message prints the **env-resolved** path (0.7.0 wording, see Finding 7) ✓ |
| 3 | `tob quest list` (before) | 0 | `no quests yet. Start one with: tob quest new "<goal>"` ✓ |
| 4 | `tob quest create "dogfood quest"` | 64 | No such subcommand — task named it "create"; the real command is `new` |
| 5 | `tob quest new "dogfood quest"` | 0 | Created `q-1` ✓ |
| 6 | `tob quest log q-1 "first log line for dogfood audit"` | 0 | Appended; output includes the `No handoff yet.` placeholder line (see Finding 4) |
| 7 | `tob quest list` (after) | 0 | `⬜ q-1  quest  waiting  dogfood quest` ✓ |
| 8 | `tob vault find "dogfood"` (before init) | 1 | No match — exit 1, no output (by design) |
| 9 | `tob vault new inbox "dogfood note"` (before init) | 1 | `vault new: no folder inbox in the vault` — needs `init` first |
| 10 | `tob vault init` | 0 | Creates vault layout (`agents/*`, `people/`, `README.md`) ✓ |
| 11 | `tob vault new inbox "dogfood note"` (after init) | 0 | Wrote `agents/inbox/2026-12-21-dogfood-note.md` ✓ |
| 12 | `tob vault find "dogfood"` (after) | 0 | Finds the note ✓ |
| 13 | `tob ledger list` | 0 | Empty ledger, no output ✓ |
| 14 | `tob omlx status --json` | 0 | Server ok, 3 models loaded; valid JSON; no secrets printed ✓ |
| 15 | `tob daemon status` | 1 | `daemon config not found` — no daemon config in scratch (expected) |
| 16 | `tob guide models` | 0 | Shows model orchestra (shipped default team) ✓ |
| 17 | `tob image list-models` | 0 | 7 models listed ✓ |
| 18 | `tob voice list-voices` | 0 | 187 lines, 185 unique — two duplicates from `/usr/bin/say` itself (see Finding 6) |

### Verbatim failures / non-zero exits

All failure messages went to **stderr** (stdout stayed clean — verified by
capturing the streams separately on a single run of the failing commands). These
failures are deterministic (wrong subcommand / missing prerequisite / missing
config), so no retry was performed — a retry would return identical output.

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
- `tob vault find "dogfood"` (before init) → exit **1** (no output; by design
  for no match).
- `tob daemon status` → exit **1**:
  ```
  tob daemon status: daemon config not found: /tmp/tob-dogfood.1797843773-43774/tob.toml (create it, or point TOB_SEATS at a file with a [daemon] table and [[daemon.jobs]] entries)
  ```

### `tob omlx status --json` (verified)

Parsed the output with `python3 json.load`: valid JSON, top-level keys
`cache`, `models`, `server`, `service`, `usage`. Three models loaded
(GLM-5.3-Flash-oQ4e-mtp, Qwen4-35B-A3B-oQ6e-mtp,
Ternary-Bonsai-2.5-27B-mlx-2bit), server status `ok`, service running, server
version 0.8.5. No `api_key`/`secret_key`/`password`/`token` credential keys in
the output — the only `token` strings are numeric `*_tokens` count fields. The
usage section reports today's per-model token counts (Qwen4-35B: 12 requests;
Ternary-Bonsai: 7). Note: the server reports context windows of 1,048,576 for
GLM-5.3-Flash/Qwen4-35B and 262,144 for Ternary-Bonsai — the server is the
source of truth for windows (the "256K window" house-rule phrasing is an
approximation).

### `tob agent status` (0.7.0 empty-roster message)

```
no seats configured at /tmp/tob-dogfood.1797843773-43774/tob.toml — the one seats file (override with TOB_SEATS); no characters are configured, so no panel renders
```

### Scratch tree (all writes isolated)

```
/tmp/tob-dogfood.1797843773-43774/quests/.lock
/tmp/tob-dogfood.1797843773-43774/quests/q-1/handoff.md
/tmp/tob-dogfood.1797843773-43774/quests/q-1/quest.md
/tmp/tob-dogfood.1797843773-43774/vault/agents/inbox/2026-12-21-dogfood-note.md
/tmp/tob-dogfood.1797843773-43774/vault/README.md
```

(The audit script also wrote `stdout.tmp`/`stderr.tmp`-style `out.N`/`err.N`
capture files and `run.sh` into the scratch dir; those are the harness's own,
not tob output.)

## Findings (ranked)

1. **INFO — `tob quest create` is not a subcommand (task naming mismatch, same
   as the 2026-12-20, 2026-12-19, 2026-12-18, 2026-12-17, 2026-12-16 and
   2026-12-15 passes).** The binary only has `tob quest new`; `tob quest
   create` fails with exit 64 (see verbatim output above). The task text
   names it `create`, so either the task or the command surface is stale. Not
   a defect in this pass.

2. **INFO — `tob vault new`/`find` before `init` fail by design.** `new`
   requires an initialized vault ("no folder inbox in the vault", exit 1);
   `find` on an empty vault exits 1 with no output. Ran `tob vault init` as a
   documented prerequisite; after it, both `new` and `find` work (exit 0).

3. **INFO — `tob daemon status` exits 1 on a scratch home with no daemon
   config.** Expected for a fresh scratch project (no `[daemon]` table); the
   error message is clear and actionable. Not a defect.

4. **INFO — `tob quest log` on a fresh quest bakes the "No handoff yet."
   placeholder into the handoff file (unresolved, as in the 2026-12-20,
   2026-12-19, 2026-12-18, 2026-12-17, 2026-12-16 and 2026-12-15 passes).**
   `Quest.log` uses `quest.handoffNote ?? "No handoff yet."` as the base
   content and writes it back, so the first log line lands in a file whose
   first line is the display placeholder. Verified again today,
   `quests/q-1/handoff.md` reads:

   ```
   No handoff yet.
   - 2026-12-21T09:03:08Z · first log line for dogfood audit
   ```

   The placeholder is then visible in every later `quest log` output. Not
   pinned by tests (`testQuestLogAppendsHandoffLine` only checks the note line
   is present), and not a functional defect — a cosmetic question of whether
   the placeholder belongs in the persisted note. Left for a human to decide.

5. **INFO — `tob omlx status --json` is valid JSON with no secrets** (verified
   by parsing, see above).

6. **INFO — `tob voice list-voices` shows two duplicate voices, but they come
   from `/usr/bin/say`, not tob.** The command is a raw pass-through of
   `say -v ?` (`Sources/tob/Commands/ImageVoice.swift`, `ListVoices.run` runs
   `/usr/bin/say -v ?` and prints the output verbatim). Today: 187 lines, 185
   unique; the two duplicate entries are:

   ```
   Daniel (English (UK)) en_GB    # Hello! My name is Daniel.
   Samantha (English (US)) en_US    # Hello! My name is Samantha.
   ```

   Not a tob defect. Cosmetic note: a user choosing a voice by name cannot
   distinguish the two entries, but that ambiguity exists at the OS level.

7. **INFO — 0.7.0 surface changes observed, all consistent (no new failures).**
   The installed binary is 0.7.0 (previous pass: 0.6.0). `tob agent status`
   on an empty roster now prints "no seats configured at \<path\> — the one
   seats file (override with TOB_SEATS); no characters are configured, so no
   panel renders" (was: "Empty roster; …"). `tob guide models` now says
   "roster: team.toml in the tob config directory" — `team.toml` is the
   operative *roster* file, distinct from the *seats* file `tob.toml`
   (`Sources/TobKit/TeamRoster.swift`, `Sources/TobKit/Seat.swift`); the two
   files are different, so the wording is consistent, not a drift. `tob
   --help` lists the current full subcommand surface (including task, council,
   party, onboard, up, update, morning-lessons, harness, agents, seat,
   providers, dashboard, context, log, projects, status, doctor, env).

## Verdict

**pass.** All listed commands work end to end in an isolated scratch HOME.
The only non-zero exits are expected: `tob quest create` (task naming; the real
command is `new`), `tob vault new`/`find` before `init` (prerequisite), and
`tob daemon status` (no daemon config in a fresh scratch home). No command
crashed and no secret was printed. The result is identical to the
2026-12-20, 2026-12-19, 2026-12-18, 2026-12-17, 2026-12-16 and 2026-12-15
passes on the command surface — no new findings; the only open code
observation is Finding 4 (the "No handoff yet." placeholder persists into the
handoff file on the first log), which remains a human decision.
