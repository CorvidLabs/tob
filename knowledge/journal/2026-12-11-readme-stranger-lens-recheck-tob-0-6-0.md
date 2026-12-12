---
id: 2026-12-11-readme-stranger-lens-recheck-tob-0-6-0
title: "README stranger-lens re-check against the installed tob 0.6.0 binary"
type: journal
tags: [chough/journal, tob/readme, tob/review]
date: 2026-12-11
time: 2026-12-11T07:37:33Z
kind: review
links: []
actor:
  - terminal: pi-reviewer (read-only primary reviewer, this session)
---
# README stranger-lens re-check against the installed tob 0.6.0 binary

Read-only re-check: every example command in `README.md` was run against the
installed `tob` 0.6.0 (`~/.local/bin/tob`). Read-only examples ran as-is; every
WRITE example was reproduced only inside a scratch HOME
(`/tmp/tob-review.KtSsKy` with `TOB_CONFIG_HOME/TOB_VAULT/TOB_QUESTS/TOB_LEDGER/
TOB_STATE/TOB_SESSIONS/TOB_WORKSPACE/TOB_SEATS` pinned), never against the real
config. The real repo was left clean (`git status` empty). No commits, no pushes,
no gate/record commands.

## Repo gates (run first, as required)

- `chough cases check` → exit **0** (`"valid": true`).
- `specsync check --strict` → exit **1**. First error:
  `⚠ Unfilled companion scaffold marker at specs/core/context.md:7 — record
  concrete architectural decisions` (65 draft-spec warnings treated as errors).
  Pre-existing, unrelated to the README.

## Per-example results

### Read-only (run as-is)

| Example | README | Exit | Outcome |
|---|---|---|---|
| `tob --version` | install | 0 | `0.6.0` ✓ |
| `tob env` | L68 | 0 | tooling summary + roster ✓ |
| `tob projects` | L194 | 0 | lists workspace projects ✓ |
| `tob status` | L192 | 1 | workspace dashboard; exit 1 = **sibling** projects (leif-notes, tob-comfy-image-glm, CorvidLabs) failing specsync. Honest, not a tob defect. |
| `tob doctor` | L193 | 0 | `_tob` chough+specsync report ✓ |
| `tob guide` | L214 | 0 | topic list ✓ |
| `tob vault ls` | ref | 0 | lists vault ✓ |
| `tob vault find 'raven'` | L196 | 0 | regex search ✓ |
| `tob context` | L200 | 0 | cross-project briefing ✓ |
| `tob quest list` | ref | 0 | lists quests ✓ |
| `tob quest handoff q-1` | L203 | 0 | goal/status/subquests/handoff ✓ |
| `tob omlx status --json` | L210 | 0 | server report, no key ✓ |
| `tob agent status` | L229 | 0 | roster panel + ledger provenance ✓ |
| `tob agent qwen4 status` | ref | 0 | per-seat panel ✓ |
| `tob agent qwen4 status --json` | L211 (valid-seat variant) | 0 | JSON ✓ |
| `tob agent status --json` | L229 | 64 | refuses — README documents the bare form refuses ✓ |
| `tob agent council` | L235 | 1 | refuses, points to `tob council party` ✓ |
| `tob agent party` | L235 | 1 | refuses ✓ |
| `tob seat list` / `tob seat show qwen4` | ref | 0 | ✓ |
| `tob providers list` | ref | 0 | ✓ |
| `tob providers test omlx` | ref | 1 | exit 1: stale model `flint-oQ4e` in local providers.toml (machine drift; honest error) |
| `tob ledger list` | ref | 0 | ✓ |
| `tob ledger verify` | ref | 0 | hash chain ok ✓ |
| `tob state` | ref | 0 | ✓ |
| `tob voice list-voices` | ref | 0 | ✓ |
| `tob image list-models` | ref | 0 | 7 models, matches README ✓ |
| `tob daemon status` | L310 | 0 | job table; minor column-collision glitch on a long job name (see findings) |

### WRITE (scratch HOME only)

| Example | README | Exit | Outcome |
|---|---|---|---|
| `tob vault init` | L95 | 0 | creates layout; does **not** `git init` |
| `tob vault new inbox "first note"` | L96 | 0 | dated note written ✓ |
| `tob vault find 'first note'` | L97 | 0 | finds it ✓ |
| `tob quest new "learn tob"` | L98 | 0 | `q-1` ✓ |
| `tob vault new inbox "…"` | L197 | 0 | ✓ |
| `tob vault sync` | L198 | 1 | `git add failed … not a git repository` — sandbox vault not git; `init` doesn't git-init (see findings) |
| `tob context remember "…"` | L201 | 0 | remembered (sandbox workspace) ✓ |
| `tob quest new "Ship X"` | L202 | 0 | `q-2` ✓ |
| `tob --as qwen quest log q-1 "…"` | L267 | 0 | `usage xp: no character 'qwen' — xp refused`; quest log still written (XP display-only) |
| `TOB_AS=bonsai tob quest done q-1` | L268 | 0 | `usage xp: no character 'bonsai' — xp refused`; quest done ✓ |
| `tob image generate "…" --model flux-schnell` | L206 | 0 | sandbox: documented "backend not yet set up" branch (no download/generation) |
| `tob image 3d input.png --restyle "…"` | L207 | 1 | `no such image at …/input.png` — clean named error on the placeholder path |
| `tob voice speak "hello world"` | L208 | 0 | spoke ✓ |

### Not run (reasons)

- `tob onboard` (L106, L112-113): `--help` verified — flags `--yes`,
  `--omlx-url`, `--quest`, `--timeout` match the README. Full run not executed:
  needs a reachable oMLX server + `hc` and drives/spawns agent seats.
- `tob dashboard open` (L212) / `run` / `install` / `uninstall`: not run —
  `open`/`run` open a browser, internally run `hc ls`, and `run` is a
  per-minute watcher; `install` makes a real launchctl change
  (`TOB_LAUNCHCTL_DRY_RUN` is honored only in `Up.swift`, not Dashboard).
- `tob hc run` (L215) / `tob hc ls` / `tob agents`: not run — forwards to /
  shells `hc ls` (instruction: do not run `hc`).
- `tob daemon` (resident) / `--once` (L306-308): not run — resident loop /
  drives job seats (spawns agents). `tob daemon status` was run.
- `tob harness run`, `tob council party`, `tob party cast`,
  `tob agent send|stop|do`, `tob ledger ci-sync`: not run — spawn agents or use
  the network (`gh`). Surfaces verified via `--help`.
- Install/build lines (`fledge run install`, `swift build`, `install`,
  `curl … | bash`): not run — would modify the system / rebuild / hit network.

## Findings (ranked)

1. **MEDIUM — `tob agents` (README L231) is absent from the installed binary.**
   `tob agents` → exit **64**, `Error: Unexpected argument 'agents'`. The command
   is registered in current source (`Sources/tob/Commands/AgentsCommand.swift`,
   `Sources/tob/Tob.swift:184`, added in f0da0a55 #122, 2026-12-10 19:21), but
   `~/.local/bin/tob` is a copy of the stale `.build/release/tob` (built 15:30,
   pre-#122) and `.build/release/tob` also lacks it. Same symptom as the #119
   `tob up` bug. README + source are consistent; the deployed binary is stale.
   **Fix:** `fledge run install` / rebuild from current HEAD so #122 is included,
   then re-verify `tob agents` and that `tob --help` lists it.

2. **MINOR — `tob vault sync` (L198) needs the vault under git; `tob vault init`
   (L95) does not create one.** The documented init → new → sync sequence fails on
   a clean machine: `git add failed in …/vault/agents: fatal: not a git
   repository` (exit 1). It works on an existing version-controlled vault (the
   intended environment). **Fix:** `git init` the vault inside `tob vault init`,
   or state the git prerequisite before `sync`.

3. **MINOR — `tob daemon status` (L310) job-table alignment breaks on a long job
   name.** Observed `night-readme-recheckqwen4 … running since …Zrunning` — the
   JOB and SEAT columns collide and the outcome text is garbled. **Fix:** pad or
   truncate the JOB column to a fixed width.

4. **INFO (machine drift, not a README defect) — seat-name examples use `qwen`.**
   `tob agent qwen status --json` (L211) and `tob --as qwen …` (L267) assume a
   seat named `qwen`; this machine's roster names it `qwen4`, so both refuse here
   (`unknown character panel: qwen` / `no character 'qwen' — xp refused`). On a
   fresh `tob onboard` install the seat is `qwen` (the `team.toml` roster key), so
   the examples are correct for the documented fresh-install path. Optionally note
   that the seat name depends on your roster.

5. **INFO (machine drift) — `tob providers test omlx` exits 1** because local
   `providers.toml` still lists retired model `flint-oQ4e`, missing from the
   server `/models`. Honest error; Flint was retired 2026-12-06. Clean up
   `providers.toml`.

6. **INFO — `tob status` (L192) exits 1** on this machine only because sibling
   projects have failing specsync checks; expected workspace-wide behavior.

## Verdict

**pass** — the README's documented path is substantially correct and no example
crashed, leaked a secret, or misbehaved. The one hard mismatch (`tob agents`) is
a stale-deploy artifact (command present in source, absent from the installed
binary), resolved by a rebuild rather than a README edit. Findings 2-3 are minor
robustness/doc gaps; 4-6 are local-machine drift, not README errors.
