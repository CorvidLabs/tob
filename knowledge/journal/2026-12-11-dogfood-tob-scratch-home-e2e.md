---
id: 2026-12-11-dogfood-tob-scratch-home-e2e
title: "Dogfood pass: tob end-to-end in an isolated scratch HOME"
type: journal
tags: [chough/journal, tob/dogfood, tob/review]
date: 2026-12-11
time: 2026-12-11T09:20:30Z
kind: review
links: []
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
- Active session: `2026-12-10-bootstrap-up-command` (objective: "tob up", the
  TOB-11/TOB-13 control-plane bootstrap). This is a **different change** than
  this audit.
- `chough next` `Next:` line: "Continue intent: Read scoped intent and native
  status, then choose the next action within the authorized scope." — that is the
  bootstrap-up change's next step, not this task.
- This task is a **report-only audit** ("No commits, no pushes, no gate or
  record commands. Report-only."), not a Chough change. I followed the repo's
  established convention for read-only audits (cf.
  `knowledge/journal/2026-12-11-readme-stranger-lens-recheck-tob-0-6-0.md`): the
  journal note was written directly; no session was created; no `stage
  advance`/`skip`; no gate/record commands; no commits.

## Scratch HOME setup

Temp dir `/tmp/tob-dogfood.97C3uQ` with every tob config path pinned to it:

- `TOB_CONFIG_HOME=/tmp/tob-dogfood.97C3uQ/config`
- `TOB_QUESTS=/tmp/tob-dogfood.97C3uQ/quests`
- `TOB_LEDGER=/tmp/tob-dogfood.97C3uQ/ledger`
- `TOB_VAULT=/tmp/tob-dogfood.97C3uQ/vault`
- `TOB_SEATS=/tmp/tob-dogfood.97C3uQ/tob.toml` (absent → empty roster)

All writes (quest, vault, ledger) landed in the scratch dir only. The real
config was read (seats file, to investigate one message) but never written.

## Command results

| # | Command | Exit | Outcome |
|---|---|---|---|
| 1 | `tob --help` | 0 | Lists all subcommands ✓ |
| 2 | `tob agent status` | 0 | Empty roster; message prints the default path (see Finding 1) |
| 3 | `tob quest list` (before) | 0 | `no quests yet. Start one with: tob quest new "<goal>"` ✓ |
| 4 | `tob quest create "dogfood quest"` | 64 | No such subcommand — task named it "create"; the real command is `new` |
| 5 | `tob quest new "dogfood quest"` | 0 | Created `q-1` ✓ |
| 6 | `tob quest log q-1 "first log line for dogfood audit"` | 0 | Appended to handoff ✓ |
| 7 | `tob quest list` (after) | 0 | `q-1  quest  waiting  dogfood quest` ✓ |
| 8 | `tob vault find "dogfood"` (before) | 1 | No match — exit 1, no output (by design) |
| 9 | `tob vault new inbox "dogfood note"` (before init) | 1 | `vault new: no folder inbox in the vault` — needs `init` first |
| 10 | `tob vault init` | 0 | Creates vault layout (`agents/*`, `people/`, `README.md`) ✓ |
| 11 | `tob vault new inbox "dogfood note"` (after init) | 0 | Wrote `agents/inbox/2026-12-11-dogfood-note.md` ✓ |
| 12 | `tob vault find "dogfood"` (after) | 0 | Finds the note ✓ |
| 13 | `tob ledger list` | 0 | Empty ledger, no output ✓ |
| 14 | `tob omlx status --json` | 0 | Server ok, 3 models loaded; no secrets printed ✓ |
| 15 | `tob daemon status` | 1 | `daemon config not found` — no daemon config in scratch (expected) |
| 16 | `tob guide models` | 0 | Shows model orchestra (shipped default team) ✓ |
| 17 | `tob image list-models` | 0 | 7 models listed ✓ |
| 18 | `tob voice list-voices` | 0 | Full voice list (names, locales, sample lines) ✓ |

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
  tob daemon status: daemon config not found: /tmp/tob-dogfood.97C3uQ/tob.toml (create it, or point TOB_SEATS at a file with a [daemon] table and [[daemon.jobs]] entries)
  ```

### Note on the task's command names

- The task named the quest-creation command `tob quest create`; the binary has
  no `create` subcommand — the actual command is `tob quest new`. `tob quest
  create` fails (exit 64); `tob quest new` works (exit 0).
- The task listed `tob vault find/new` but not `tob vault init`; on a fresh
  vault, `new` requires `init` first (it throws "no folder inbox in the vault"
  otherwise). I ran `init` as a prerequisite so `new` could be exercised.

## Findings (ranked)

1. **MINOR — `tob agent status` empty-roster message ignores the TOB_SEATS /
   TOB_CONFIG_HOME override.** When the roster is empty and an override is set,
   the message prints the hardcoded default path instead of the path actually
   consulted:
   ```
   no seats configured at /Users/tob/.config/tob/tob.toml — the one seats file
   (override with TOB_SEATS); no characters are configured, so no panel renders
   ```
   even though `TOB_SEATS=/tmp/tob-dogfood.97C3uQ/tob.toml` is the file that was
   actually read. `tob daemon status` correctly prints the overridden path
   (`/tmp/tob-dogfood.97C3uQ/tob.toml`). The roster is loaded from the
   env-resolved path (`AgentStatus.characterRoster` → `SeatsConfig.configHome` +
   `TOB_SEATS`), so only the message text is wrong. **Fix:** print the
   env-resolved seats path in the empty-roster message.

2. **INFO — `tob vault find` exits 1 with no output on a no-match, by design.**
   `VaultLedger.swift` (`if !foundAny { throw ExitCode(1) }`) uses the grep-like
   convention. Not a defect, but worth documenting that exit 1 (silent) means
   "no match", not "error", since it is easy to misread as a failure.

3. **INFO — `tob vault new` requires `tob vault init` on a fresh vault.** The
   documented `init → new → find` sequence only works after `init` creates the
   `agents/` folders; `new` alone on an empty vault fails with "no folder inbox
   in the vault". Matches the README order (init is listed before new), so not a
   defect — but the "scratch project" path should start with `init`.

4. **INFO — `tob daemon status` exits 1 on a scratch home with no daemon config.**
   Expected for a fresh scratch project (no `[daemon]` table); the error message
   is clear and actionable. Not a defect.

5. **INFO — `tob guide models` shows the shipped default team even with an empty
   config.** `TeamRoster.loadOrShippedDefault` falls back to the baked-in roster
   (orchestrator / general agent / worker + retired list), so the command always
   renders a roster. Useful; note it reflects the binary's shipped default, not
   the user's config, when the seats file is absent.

## Verdict

**pass.** All listed commands work end to end in an isolated scratch HOME. The
only genuine issue is Finding 1 (a misleading default path in the `agent status`
empty-roster message); the rest are informational or expected behavior for a
fresh scratch project. No command crashed, and no secret was printed. The two
non-zero exits that are "failures" (`quest create`, `vault new` before init)
stem from the task's command naming / a missing prerequisite, not from tob
defects.
