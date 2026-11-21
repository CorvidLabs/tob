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
human_review: pending
---

# Running oMLX

oMLX is the local OpenAI-compatible server on this Mac. The whole orchestra —
GLM-5.3-Flash, Qwen3.8 27B, Inkling-2-Mini and Flint — runs on it. This doc covers
the service, logs, the `~/.omlx/ready` links, adding a model, the API key, the SSD
cache, the Reload button warning, the thinking-and-effort table, and
`tob omlx status`.

## The service

- **oMLX 0.8.2**, installed as the Homebrew service `sh.brew.omlx`:
  `omlx start`, `omlx stop`, `omlx restart`, and `brew services info jundot/omlx/omlx`.
- It listens at `http://127.0.0.1:8000/v1` — localhost only.
- It needs an API key, kept in the Keychain as service `omlx`.
- 2026-11-21, `brew services list` shows `omlx   started   tob  ~/Library/LaunchAgents/sh.brew.omlx.plist`.
- It serves the model folders linked in `~/.omlx/ready/`; the downloads live in
  `~/.omlx/models/`.
- All four seated models together use about 307 GiB of the 467 GiB oMLX ceiling.
  That ceiling sits below Apple's default GPU cap on this Mac (480 GiB). The oMLX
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

`~/.omlx/ready/` holds symlinks to verified models only, and oMLX's `--model-dir`
points there. `ls -la ~/.omlx/ready/` on 2026-11-21 shows:

```
flint-oQ4e -> ../models/flint-oQ4e
GLM-5.3-Flash-oQ6e-mtp -> ../models/GLM-5.3-Flash-oQ6e-mtp
Inkling-2-Mini-oQ4e-mtp -> ../models/Inkling-2-Mini-oQ4e-mtp
Qwen3.8-27B-oQ6e-mtp -> ../models/Qwen3.8-27B-oQ6e-mtp
```

Downloads live in `~/.omlx/models/` (plus `flint-int4`, which is kept for a
TensorFold trial and does **not** load in oMLX — see below). A model is served only
by being symlinked into `~/.omlx/ready/`.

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
- `RecursiveSI/flint-int4` does **not** load in oMLX:
  `Expected shape (150144, 256) but received shape (150144, 2048) for …embed_tokens.weight`.
  Its embeddings are unquantized, but oMLX's VLM loader treats them as 4-bit.

## The API key in the Keychain

- The key is created in the oMLX dashboard and copied into the Keychain as service
  `omlx`.
- Pi reads it with:
  `"apiKey": "!security find-generic-password -s omlx -w"`
- Never print, commit or write the key into any file. Do not call
  `/admin/api/stats` — it returns the key.

## The SSD cache

- `~/.omlx/cache`, capped at 200 GB by `cache.ssd_cache_max_size` in
  `~/.omlx/settings.json`. It survives restarts and upgrades: a cached 32K prompt
  starts in 0.05–0.45 s.
- 2026-11-21, `du -sh ~/.omlx/cache` → `248G`. That is over the 200 GB cap; the
  2026-11-20 vault note said 246 GiB on disk including 37 GiB of GDN sidecars.
  Watch it.
- The hot-cache write-through and the idle timeout are settings in
  `~/.omlx/settings.json`; do not change them without Leif's OK.

## The Reload button warning

The dashboard's **Reload button aborts every in-flight request** (it calls
`POST /admin/api/reload`, on the Models and Settings tabs). To see what is loaded,
refresh the page (Cmd-R) or call `GET /health`. Do not press Reload.

## Thinking and effort

Pi sends its thinking level as `reasoning_effort`, and each model's chat template
reads it differently. Pi's default level is `medium` (`defaultThinkingLevel` is
unset in `~/.pi/agent/settings.json`). The Herdr templates use `:high`.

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

## `tob omlx status` (being added 2026-11-21)

Flint is adding this command in step 1A of the Round 1 plan. It is **not in this
checkout yet**; nothing here is verified against a running binary. The spec, from
the plan:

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

## The seated models

| Model (Pi id) | Seat |
|---|---|
| `omlx/GLM-5.3-Flash-oQ6e-mtp` | Orchestrator (`glm53-orchestrator`); `qwen38-checker` before every human gate |
| `omlx/Qwen3.8-27B-oQ6e-mtp` | Primary reviewer / everyday chat (`qwen38-reviewer`); checker (`qwen38-checker`) |
| `omlx/Inkling-2-Mini-oQ4e-mtp` | Second reviewer, other family (`inkling2-reviewer`) |
| `omlx/flint-oQ4e` | Worker (`flint-worker`); deep reviewer (`flint-reviewer`) |

Ollama and Nemotron are retired (2026-11-20). Ollama is installed but stopped, with
its models on disk; delete them around 2026-11-27 if oMLX holds up.
