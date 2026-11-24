---
title: How to check the oMLX service on this Mac
date: 2026-11-21
author_model: omlx/Inkling-2-Mini-oQ4e-mtp
family: Thinking Machines
role: second reviewer
kind: knowledge
tags: [model:inkling2, family:thinking-machines, role:second-reviewer, needs-review]
sources: [~/local-ai-bakeoff/onboarding-2026-11-21/MODEL-FACTS-2026-11-21.md, ~/Agents/vault/inbox/2026-11-20-omlx-migration-and-glm-5-3-flash-on-the-m5-ultra.md, commands run 2026-11-21: curl -s http://127.0.0.1:8000/health, brew services list, du -sh ~/.omlx/cache, ls -la ~/.omlx/ready/]
agent_review: {by: omlx/flint-oQ4e (flint-reviewer), date: 2026-11-21, verdict: pass, notes: changes on first review (GPU-cap wording), fixed in 6297039; pass on re-check; specsync finding discounted, no specs/ expected here}
human_review: approved (Leif, 2026-11-24, "I approve")
---

# How to check the oMLX service

Reusable checks for the oMLX service (oMLX 0.8.2, Homebrew service `sh.brew.omlx`)
on this Mac. All read-only.

## Service state

```sh
brew services list | grep omlx
# → omlx   started   tob  ~/Library/LaunchAgents/sh.brew.omlx.plist
```

Also: `omlx start` / `omlx stop` / `omlx restart`, and
`brew services info jundot/omlx/omlx`.

## Health (no key needed)

```sh
curl -s http://127.0.0.1:8000/health
```

2026-11-21 output:
`{"status":"healthy","default_model":"GLM-5.3-Flash-oQ6e-mtp","engine_pool":{"model_count":4,"loaded_count":4,...}}`

Do NOT call `/admin/api/stats` — it returns the API key.

## Logs

- `/opt/homebrew/var/log/omlx.log`
- `~/.omlx/logs/server.log`

## Served models

`~/.omlx/ready/` holds symlinks to verified models only; oMLX's `--model-dir` points
there. Downloads live in `~/.omlx/models/`. Adding a model means downloading to
`~/.omlx/models/`, checking the files, and symlinking into `~/.omlx/ready/`.

## SSD prefix cache

```sh
du -sh ~/.omlx/cache
```

2026-11-21: `248G ~/.omlx/cache` against the 200 GB cap in
`~/.omlx/settings.json` (`cache.ssd_cache_max_size`). The 2026-11-20 vault note said
246 GiB including 37 GiB of GDN sidecars; the cap is 200 GB, so watch it. The cache
survives restarts and upgrades: a cached 32K prompt starts in 0.05–0.45 s.

## API key

Pi reads the key with:

```json
"apiKey": "!security find-generic-password -s omlx -w"
```

Never print, commit or write the key into any file.

## Dashboard gotcha

The dashboard's **Reload button aborts every in-flight request** (it calls
`POST /admin/api/reload`). To see what is loaded, refresh the page (Cmd-R) or call
`GET /health`. Do not use the Reload button.
