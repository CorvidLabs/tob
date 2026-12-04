---
change: tob-swift-split-by-verb-family-sources-tob-commands-gets-one-file-per-family-agent-swift-quest-swift-vaultledger-swift
artifact: testing
---

# Testing

- swift build 0; full swift test twice with zero failures.
- python3 tools/lint_limits.py exit 0, no Tob.swift lines.
- Surface check: build the pre-split binary from main, save
  OVERVIEW: Tob's local agent/CLI toolkit on this Mac (M5 Ultra, 512 GB RAM).

TOB's value-add layer: durable cross-project memory (context), a workspace
dashboard (status/doctor), local image and voice, and an environment
snapshot. `tob hc` forwards to Herdr Core (`hc`) unchanged. chough,
specsync, and hi are not forwarded — run those binaries directly.
TobKit links AppState, Scribe and Plugin (local Swift packages).

USAGE: tob <subcommand>

OPTIONS:
  --version               Show the version.
  -h, --help              Show help information.

SUBCOMMANDS:
  env                     Print this machine's local tooling environment
                          summary.
  projects                List known local projects on this Mac (the workspace
                          TOB can reach into).
  status                  Workspace dashboard — chough + specsync status across
                          known projects.
  doctor                  Run `chough status` and `specsync check` together in
                          one combined report.
  vault                   The one agent vault: agents/ holds agent notes,
                          people/ holds human notes.
  state                   Confirm AppState is wired into the `tob` toolkit.
  log                     Emit a few log lines through Scribe (TobKit's logger).
  context                 TOB's cross-project briefing and durable memory (by
                          domain).
  quest                   Tob quests: one goal per quest, side quests beside
                          it, and subquests that let one agent reset its
                          context and resume.
  guide                   Copy-pasteable reference for chough, specsync, hi,
                          and the model orchestra.
  image                   Local image generation on this Mac.
  voice                   Local text-to-speech on this Mac.
  hc                      Forward arguments to Herdr Core (`hc`).
  harness                 Drive agent harnesses through the conductor-facing
                          harness trait (Herdr Core backend here).
  seat                    Seats: agent runtime + model + provider + harness
                          bindings from the user config.
  omlx                    Local oMLX model server status (server, memory,
                          models, usage, live, SSD cache).
  dashboard               A live, one-screen HTML status page (oMLX, agents,
                          downloads, tests), rebuilt every minute.
  agent                   Seated agent driving (name-first: tob agent <name>
                          status | send | stop | do quest) and the character
                          panel roster (tob agent status).
  council                 Convene an advisor poll: fan the message out to
                          advisor seats in turn, collect verdicts.
  party                   Parties: cast a party and write the pinned party file.
  ledger                  The evidence ledger: append-only hash-chained
                          award/evidence events.
  onboard                 Take a fresh Apple Silicon Mac with a local model
                          server to a verified seated party in under five
                          minutes.

  See 'tob help <subcommand>' for detailed help. + every subcommand's --help; diff against the post-split
  binary's identical invocation — byte-identical.

## Requirement evidence

| Requirement | Evidence |
|-------------|----------|
| REQ-core-46 | Tob.swift 3,674 → 746 lines; nine Commands/ files all ≤ 800 (Agent 545, AgentStatus 399, Quest 375, VaultLedger 468, ImageVoice 493, Omlx 186, Harness 235, Dashboard 138, Show 136); lint exit 0 with the Tob.swift entry deleted and no removable warning; FULL recursive help tree byte-identical pre/post (worktree build of main vs split build; /tmp/hpre diff /tmp/hpost empty); swift test 484/0 twice; rune live leg 7/7 and herdr leg 7/7 post-split (Qwen4-backed smoke seats). |
