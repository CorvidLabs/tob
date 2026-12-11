---
title: Running oMLX on this Mac
date: 2026-11-21
author_model: omlx/Inkling-2-Mini-oQ4e-mtp
family: Thinking Machines
role: second reviewer
kind: doc
tags: [model:inkling2, family:thinking-machines, role:second-reviewer, needs-review]
sources: [~/local-ai-bakeoff/onboarding-2026-11-21/MODEL-FACTS-2026-11-21.md, ~/Agents/vault/inbox/2026-11-20-omlx-migration-and-glm-5-3-flash-on-the-m5-ultra.md, ~/Agents/vault/inbox/2026-11-20-decision-2026-11-20-omlx-only-ollama-and-nemotron-retired.md, ~/local-ai-bakeoff/onboarding-2026-11-21/ROUND-1-PLAN.md, commands run 2026-11-21: curl -s http://127.0.0.1:8000/health, brew services list, du -sh ~/.omlx/cache, ls -la ~/.omlx/ready/, ls ~/.omlx/models]
agent_review: {by: omlx/flint-oQ4e (flint-reviewer), date: 2026-11-21, verdict: pass, notes: changes on first review (GPU-cap wording), fixed in 6297039; pass on re-check; specsync finding discounted, no specs/ expected here}
updates: [{by: claude-code (Claude Opus 5.5, coordinator), date: 2026-11-21, what: rewrote the API key, SSD cache and Reload sections from measurements and oMLX 0.8.2 source, agent_review: pending}, {by: pi worker (hc t14z), date: 2026-12-08, what: re-seated the opening and the seated-models table to the current three-model team (GLM-5.3-Flash-oQ4e-mtp, Qwen4-35B-A3B-oQ6e-mtp, Ternary-Bonsai-2.5-27B-mlx-2bit) per the team.toml roster, dropped the DeepSeek ready-dir entry, made the four-model memory line historical, marked the retired effort-table rows historical; agent_review: pending}]
human_review: pending
---

# Running oMLX

oMLX is the local OpenAI-compatible server on this Mac. The whole orchestra —
GLM-5.3-Flash-oQ4e-mtp, Qwen4-35B-A3B-oQ6e-mtp and
Ternary-Bonsai-2.5-27B-mlx-2bit — runs on it. This doc covers the service,
logs, the `~/.omlx/ready` links, adding a model, the API key, the SSD cache,
the Reload button warning, the thinking-and-effort table, `tob omlx status` and
`tob omlx usage`.

## The service

- **oMLX 0.8.2**, installed as the Homebrew service `sh.brew.omlx`:
  `omlx start`, `omlx stop`, `omlx restart`, and `brew services info jundot/omlx/omlx`.
- It listens at `http://127.0.0.1:8000/v1` — localhost only.
- It needs an API key, kept in the Keychain as service `omlx`.
- 2026-11-21, `brew services list` shows `omlx   started   tob  ~/Library/LaunchAgents/sh.brew.omlx.plist`.
- It serves the model folders linked in `~/.omlx/ready/`; the downloads live in
  `~/.omlx/models/`.
- The 2026-11-21 four-model team together used about 307 GiB of the 467 GiB
  oMLX ceiling. That ceiling sits below Apple's default GPU cap on this Mac
  (480 GiB). The oMLX
  log at 2026-11-13 (with `iogpu.wired_limit_mb` unset) shows 481280 MiB = 470 GiB —
  a value that would lower the default cap further.

Health check, no key needed:

```sh
curl -s http://127.0.0.1:8000/health
```

2026-11-21 output: `{"status":"healthy","default_model":"GLM-5.3-Flash-oQ6e-mtp","engine_pool":{"model_count":4,"loaded_count":4,...}}`

## Logs

- `/opt/homebrew/var/log/omlx.log`
- `~/.omlx/logs/server.log`

## The `~/.omlx/ready` links

`~/.omlx/ready/` holds the verified models oMLX serves (symlinks into
`~/.omlx/models/` or moved model directories), and oMLX's `--model-dir`
points there. `ls -la ~/.omlx/ready/` on 2026-12-08 shows:

```
GLM-5.3-Flash-oQ4e-mtp -> ../models/GLM-5.3-Flash-oQ4e-mtp
Qwen4-35B-A3B-oQ6e-mtp
Ternary-Bonsai-2.5-27B-mlx-2bit
```

Downloads live in `~/.omlx/models/`. A model is served only
by being present in `~/.omlx/ready/` (symlinked into `~/.omlx/models/` or
moved).

## Adding a model

1. Download the model into `~/.omlx/models/<name>/` (pin a revision and check file
   sizes against Hugging Face). Background downloads die with a Claude Code
   session; run them detached (`setsid`/`nohup` + `caffeinate`, logging to
   `~/.omlx/download-*.log`).
2. Verify the files.
3. Symlink it into `~/.omlx/ready/`.
4. Restart the service if oMLX does not pick it up (`omlx restart`).

Known pitfalls, from the 2026-11-20 migration note:

- The plain `brew install jundot/omlx/omlx` fails: no `jundot/homebrew-omlx` repo
  exists. Use `brew tap jundot/omlx https://github.com/jundot/omlx` then
  `brew install jundot/omlx/omlx --with-custom-kernel`.
- The custom kernels need the Xcode **Metal Toolchain** component
  (`xcodebuild -downloadComponent MetalToolchain`, 839 MB, no sudo). `xcrun -f metal`
  finds a stub even without it — test with `xcrun metal --version`.
- Historical note: `RecursiveSI/flint-int4` did **not** load in oMLX
  (`Expected shape (150144, 256) but received shape (150144, 2048) for …embed_tokens.weight`);
  its embeddings were unquantized, but oMLX's VLM loader treated them as 4-bit. Both Flint
  builds were removed from this machine on 2026-12-06.

## API keys: a main key and an agents' sub key

Since 2026-11-21 there are two keys. Both live only on this Mac. Never print, commit or write either key into a file.

| Key | Where it lives | Who uses it | What it can reach |
|---|---|---|---|
| **Main key** | Leif's password manager; `auth.api_key` in `~/.omlx/settings.json` (plain text, mode 0600); Keychain item `omlx` | Leif: the dashboard login; `tob omlx status` for usage | everything, including `/admin/api/*` |
| **Sub key `agents`** | Keychain item `omlx-agents` | Pi (`"apiKey": "!security find-generic-password -s omlx-agents -w"` in `~/.pi/agent/models.json`), so every agent | `/v1/*`, `/api/status`, `/v1/models/status` |

**Measured 2026-11-21, status codes only.** The sub key gets 200 on `/v1/models`, `/api/status` and `/v1/models/status`, and **401** on `/admin/api/usage` and `/admin/api/stats`. Sub keys cannot log in to the dashboard. So **an agent's key can never read the main key**: `/admin/api/stats` returns it, and only the main key reaches that endpoint.

**What the Keychain does not protect.** oMLX keeps the main key in plain text in `settings.json`, so any program running as Leif can read it. The real protections are:
- agents never need the main key
- the rule in `~/.pi/agent/AGENTS.md` against printing `settings.json` or any key
- oMLX listening on 127.0.0.1 only

**Rotating:**
1. **Main key:** set a new random ASCII key with no spaces in the dashboard. Then replace the Keychain item in your own Terminal:
   ```
   security delete-generic-password -s omlx
   security add-generic-password -s omlx -a omlx -l "oMLX main key" -w
   ```
   Restart any Pi session started before the change: it holds the old key and gets 401.
2. **`auth.secret_key`**, which signs dashboard logins:
   ```
   omlx stop
   # then set auth.secret_key to "" in settings.json
   omlx start
   ```
   oMLX generates a new one and signs out every dashboard session. Sub keys survive a restart.
3. **Sub key:** create it with `POST /admin/api/sub-keys` `{"key", "name"}` using the main key (the dashboard can too), store it in Keychain `omlx-agents`, and delete the old one.

History: on 2026-11-20/21 the old main key reached three local logs. Its two routes were a call to `/admin/api/stats`, and agents printing all of `settings.json`. That led to the 2026-11-21 rotation and the sub key (#4).

## The SSD cache

- **Where and what:** `~/.omlx/cache`, the prompt (prefix) cache. It survives restarts and upgrades: a cached 32K prompt starts in 0.05–0.45 s.
- **How the cap really works** (oMLX 0.8.2, read from the logs and `paged_ssd_cache.py`):
  - **While models run,** each loaded model's cache manager counts only its own blocks against `cache.ssd_cache_max_size` (`"200GB"`). So the folder grows past the cap: it reached ~350 GiB with four models.
  - **When a model loads,** its manager scans the whole folder. If the total is over the cap, it evicts down to it, **other models' blocks included**. For example: `scan complete: total_size=354.27 GB … skipped_incompatible=3688 blocks`, then `startup cleanup: evicted=1488, freed=154.30 GB, remaining=199.97 GB`.
  - That trim also removes blocks of removed models, but it throws away other loaded models' warm cache. One pass cut Flint from 145 to 61 GiB and Inkling-2-Mini from 120 to 45 GiB.
  - Reported upstream as `jundot/omlx#5497` (the title was corrected after this was found).
- **Measured 2026-11-21, after GLM's long-context tests:** 241 GiB in all.

  | Model | Cache |
  |---|---|
  | GLM | 108.5 GiB |
  | Flint | 61.4 GiB |
  | Inkling-2-Mini | 44.6 GiB |
  | Qwen | 8.3 GiB |
  | GDN sidecars | ~31 GiB |

  Earlier the same day, before a restart, it was 350 GiB. Gemma's orphaned blocks were deleted by hand; the trim would have removed them later.
- **Leif's decision (2026-11-21):** let it grow until the three-model consolidation (#23), then set a per-model cap (about 50 GB each).
- The hot-cache write-through and the idle timeout are settings in `~/.omlx/settings.json`. Don't change them without Leif's OK.

## The Reload button warning

The dashboard's **Reload button aborts every in-flight request and unloads every model.** It calls `POST /admin/api/reload`, on the Models and Settings tabs. To see what is loaded, refresh the page with Cmd-R or call `GET /health`. **Do not press Reload while agents run.**

On 2026-11-21 at 11:06, the log shows Reload: every model was unloaded with "immediate abort", then rediscovered. A rediscovery at 11:16 unloaded nothing.
- The 11:06 Reload cut off the GLM lead's request, and the lead sat stalled until it was interrupted and told to continue (`hc interrupt <name>`, then `hc send`).
- With nothing loaded, the dashboard looked empty, but all four models were still discovered. A model loads again on its first request; GLM takes about a minute.

## Thinking and effort

Pi sends its thinking level as `reasoning_effort`, and each model's chat template
reads it differently. Pi's default level is `medium` (`defaultThinkingLevel` is
unset in `~/.pi/agent/settings.json`). The Herdr templates use `:high`. The
table below records the 2026-11-21 measurements; its Qwen3.8 27B,
Inkling-2-Mini and Flint rows are historical — those models are retired.

| Model | Values its template accepts | Thinking off? | Pi `medium` (default) means | Pi `:high` (templates) means |
|---|---|---|---|---|
| GLM-5.3-Flash | `low`, `high`; anything else becomes `max` | no (`off` and `none` also become `max`) | `max`: the most thinking, the slowest | `high` |
| Qwen3.8 27B | off (`none`), `low`, `medium`, `xhigh` (the default) | yes | `medium` | `high` is not one of its values; oMLX accepts it without error, so it probably falls back to `xhigh` (unverified) |
| Inkling-2-Mini | a number 0.0 to 0.99 (default 0.9), or `low`, `medium`, `high`, `xhigh` | no | `medium` | `high`: the longest thinking in a test (516 chars against 110 for `low`) |
| Flint | none: its template ignores effort | no, it always thinks | no effect | no effect |

Recommended, not applied: add a `thinkingLevelMap` per model in
`~/.pi/agent/models.json` so the levels mean the same thing everywhere — GLM:
`medium` → `high`; Qwen: `high` → `xhigh` and `off` → `none`.

The Pi window is 131,072 for every model. That keeps GLM clear of oMLX's refusal of
GLM-5.3 prompts above ~197K tokens (jundot/omlx#5420). A cold 130K-token GLM prompt
takes 68 s to the first token.

## `tob omlx status` (shipped 2026-11-21)

Built in oMLX team round 1 (step 1A) and verified against a running server. The
shipped behavior:

- **Base URL:** `http://127.0.0.1:8000`, or `--url`.
- **API key:** the env var `OMLX_API_KEY`, otherwise
  `/usr/bin/security find-generic-password -s omlx -w`. Never print the key.
  Never call `/admin/api/stats`: it returns the key.
- **Calls** (GET, `Authorization: Bearer <key>`):
  - `/api/status`: version, uptime, models loaded/discovered, active and waiting
    requests, token totals, cache efficiency, average prefill and generation tok/s,
    model memory used and max, custom kernels.
  - `/v1/models/status`: per model `id`, `loaded`, `actual_size` (or `estimated_size`),
    `model_context_length`, `reasoning_efforts`, `pinned`, `last_access`.
  - `/admin/api/usage?range=<r>`: `r` is one of `today` (default), `yesterday`, `7d`,
    `30d`, `90d`, `month`, set with `--range`. Show `totals` (requests, prompt, cached,
    completion and total tokens, cache efficiency, prefill and generation tok/s) and
    `models[]` with the same per model.
- **Also shows:** the SSD cache size on disk — the size of `~/.omlx/cache` against
  `cache.ssd_cache_max_size` in `~/.omlx/settings.json` — and the service state (whether
  `brew services list` shows `omlx` started).
- **Pretty output:** sections Server, Memory (with a text bar), Models (an aligned
  table with ●/○ for loaded), Usage (`--range`), Live, and SSD cache. Tokens get
  thousands separators and sizes are in GiB.
- **`--json`:** prints one combined JSON object, without secrets.
- **When the server is down:** prints
  `oMLX is not reachable at <url> (start it with: omlx start)` and exits 1.

## `tob omlx usage` — the daily usage snapshot (quest q-13-1)

`tob omlx status` prints the usage report and drops it. `tob omlx usage` keeps it:
one JSON row per (day, model) in `~/.local/share/tob/usage/daily.jsonl`, so a day's
numbers survive the server's window moving on.

```
tob omlx usage                      # today, the default range
tob omlx usage --range 7d --json    # print the rows it wrote
tob omlx usage --url http://127.0.0.1:8000
```

- **Reads** the same report `tob omlx status` reads, through the same client, base URL
  resolution, key and `--range` vocabulary (`today`, `yesterday`, `7d`, `30d`, `90d`,
  `month`). It never calls `/admin/api/stats` — that endpoint returns the key — and no
  key or token reaches the file, stdout or stderr.
- **Row keys, exactly these nine:** `date` (the local calendar day the snapshot ran,
  `yyyy-MM-dd`), `model`, `requests`, `completion_tokens`, `prompt_tokens`,
  `total_tokens`, `generation_tps`, `generation_seconds`, `cache_efficiency`. Counts
  are integers; a field the server omits is recorded as `0`, never invented.
- **Idempotent:** running it again the same day updates that day's rows with the newer
  numbers instead of appending a copy, and leaves other days alone. The merge key is
  `(date, model)`. A line on file that is not a row is counted and reported on stderr,
  never dropped in silence.
- **`$TOB_USAGE`** overrides the data directory, the way `$TOB_LEDGER` does for the
  ledger — tests point it at a temp directory.
- **The day is the run's local day, not the server's.** `--range` picks the server's
  window; the row is filed under today's local date. A snapshot run just after
  midnight files the previous night's `today` numbers under the new day.
- **Key:** the usage endpoint is admin-scoped, so it needs the main key — the agents'
  sub key gets 401 there (measured 2026-11-21, above). Run it as Leif, or with
  `OMLX_API_KEY` set to a key that may read usage.
- **When the server is down:** the same plain not-reachable line as `tob omlx status`,
  exit 1, and no file written.

## The seated models

The operative roster is `team.toml` in the tob config directory
(`~/.config/tob/team.toml`, `TOB_CONFIG_HOME` override): `tob guide models`,
the dashboard and `tob onboard` render from that file, and seat swaps are
config edits — never code PRs. A missing file renders the shipped default —
the team below (seats set by Leif 2026-12-06, amended 2026-12-07):

| Model (Pi id) | Seat |
|---|---|
| `omlx/GLM-5.3-Flash-oQ4e-mtp` | Orchestrator (`glm53-orchestrator`) and second reviewer (`glm53-reviewer`) |
| `omlx/Qwen4-35B-A3B-oQ6e-mtp` | General agent / everyday chat (`qwen4-worker`); primary reviewer (`qwen4-reviewer`); checker (`qwen4-checker`) |
| `omlx/Ternary-Bonsai-2.5-27B-mlx-2bit` | Worker (`bonsai-worker`); review support (`bonsai-reviewer`) |

Retired — do not launch: Qwen3-Coder-Next (2026-12-07), Flint (2026-12-06),
Qwen3.8 (2026-12-04), Inkling-2-Mini and Inkling-2-Small (2026-11-21),
DeepSeek-V4.1-Flash, Ollama, Nemotron and Gemma (2026-11-20). No Herdr
template runs Claude. The full inventory and measured context windows are in
[MODELS.md](MODELS.md).
