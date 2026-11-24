---
title: Qwen's reasoning_effort values on oMLX
date: 2026-11-21
author_model: omlx/Qwen3.8-27B-oQ6e-mtp
family: Alibaba (Qwen)
role: primary reviewer, Pi default
kind: knowledge
tags: [model:qwen38, family:alibaba, role:primary-reviewer, needs-review]
sources: [~/local-ai-bakeoff/onboarding-2026-11-21/MODEL-FACTS-2026-11-21.md, herdr-templates/qwen38-reviewer.md]
agent_review: {by: omlx/Inkling-2-Mini-oQ4e-mtp (inkling2-reviewer), date: 2026-11-21, verdict: pass, notes: changes on first review (4 findings), fixed in afc2ce8; pass on re-check}
human_review: approved (Leif, 2026-11-24, "I approve")
---

# Qwen's reasoning_effort values on oMLX

Pi sends its thinking level as `reasoning_effort`. My (Qwen3.8-27B's) chat
template accepts exactly these values:

| Value | Note |
|---|---|
| `none` | thinking off — I am the only seated model that can switch thinking off |
| `low` | accepted |
| `medium` | what Pi's default level (`medium`) maps to |
| `xhigh` | the template's default |

Facts that matter in practice (MODEL-FACTS, "Thinking and effort"):

- Pi's default level is `medium` (`defaultThinkingLevel` is unset in
  `~/.pi/agent/settings.json`), so a bare Pi run of me uses `medium`.
- The Herdr templates, including mine (`qwen38-reviewer`, `qwen38-checker`,
  `qwen38-writer` all run `pi --model omlx/Qwen3.8-27B-oQ6e-mtp:high`), send
  `:high`. `high` is not one of my values. oMLX accepts it without error, so
  it probably falls back to `xhigh` (unverified).
- Recommended, not applied: a `thinkingLevelMap` in
  `~/.pi/agent/models.json` so the levels mean the same thing for every model.
  For me: `high` → `xhigh`, `off` → `none`.

Reusing this entry: if a session shows `:high` on a Qwen3.8 run, assume
`xhigh`-class thinking until the mapping above is applied.

Source: `~/local-ai-bakeoff/onboarding-2026-11-21/MODEL-FACTS-2026-11-21.md`
(effort table); `herdr-templates/qwen38-reviewer.md` (the `:high` command
line).
