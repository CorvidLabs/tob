---
change: the-dashboard-renders-a-party-card-each-seated-character-s-level-and-xp-toward-the-next-level-beside-every-model-s
artifact: context
---

# Context

Quest q-13-4 (q18). The dashboard page (`tob dashboard run`, REQ-dash-1) renders
seven cards; the newest, "Throughput" (REQ-dashboard-4, PR #132), reads
`daily.jsonl`, the usage history `tob omlx usage` writes. Nothing on the page
shows the **party**: the seated characters, their levels, or what each model is
generating right now. `tob agent status` knows all of it; the page does not.

Measured on this machine before any edit:

- The seats roster is `~/.config/tob/tob.toml` (`[seats.*]`, `TOB_SEATS`
  override): seven seats — glm53, qwen4, bonsai, bonsai-review, grok,
  weekly-facts, rune-smoke. `tob agent status` prints
  `BONSAI Lv 4 · 366/388 xp` and friends.
- The XP the panel prints comes from `CharacterCompute.state(character:rows:
  source:config:now:ledgerEvents:xpSources:runtime:liveSeats:)`
  (`Sources/TobKit/CharacterScorecard.swift`), fed by three sources read in
  `Sources/tob/Commands/AgentStatus.swift`: the per-seat scorecard files
  `<TOB_WORKSPACE>/docs/evidence/<seat>-scores.jsonl` (plus alias files through
  `XpSourcesConfig.resolveName`), the evidence ledger
  `~/.local/share/tob/ledger/events.jsonl`, and `xp.toml`.
- **The runtime inputs live in the executable target, not in TobKit.** The
  panel's two live bars — today's oMLX requests attributed per seat
  (`AgentStatus.requestsBySeat`) and the own-session tok/s
  (`AgentStatus.runtimeSources`) — are computed in `Sources/tob/Commands/`,
  which TobKit cannot depend on. This is the one real constraint on the design
  and it is carried to the gate as an open question (see `plan.md`).
- `~/.local/share/tob/usage/daily.jsonl` holds three rows, all `2026-12-11`:
  GLM-5.3-Flash-oQ4e-mtp (138 923 tok / 2480.09 s / 56.015 tps),
  Qwen4-35B-A3B-oQ6e-mtp (409 420 / 4344.57 / 94.237),
  Ternary-Bonsai-2.5-27B-mlx-2bit (125 390 / 3824.18 / 32.789). For each,
  tokens ÷ seconds equals the recorded `generation_tps`.
- A seat's `model` is written with the provider prefix (`omlx/Qwen4-35B-A3B-…`)
  while a usage row's `model` carries no prefix, so the two need a documented
  join. Grok's model is `grok-cli (SuperGrok/X Premium subscription)` and joins
  nothing.
- `~/.config/tob/` holds no `xp.toml`, so `XpSourcesConfig.load` returns
  `.default` here; `~/.local/share/tob/characters` does not exist, and nothing
  in the tree writes it, so the stored character block is not a source.

What a session picking this up mid-flight needs:

- `Sources/TobKit/Dashboard.swift` is **795 lines of an 800-line ceiling**
  (`tools/lint_limits.py`), so every new symbol goes in a new
  `Sources/TobKit/DashboardParty.swift`, exactly as q-13-2 did for the
  throughput card.
- The q-13-2 lesson still holds: a hand-written `daily.jsonl` fixture needs the
  recorder's **full nine-key row shape** or `OmlxUsageHistory.read` skips it
  (`cache_efficiency, completion_tokens, date, generation_seconds,
  generation_tps, model, prompt_tokens, requests, total_tokens`).
- `DashboardTests.swift` already carries the `usageRow(_:…)` fixture helper and
  the throughput pins; the party pins go beside them.
- `tob agent status --json` (the bare-verb roster form) exits 1 with
  "Unknown option '--json'" on this build — only `tob agent <seat> status
  --json` parses. Pre-existing, outside this change, recorded here so nobody
  routes the card through a subprocess of a broken form.
