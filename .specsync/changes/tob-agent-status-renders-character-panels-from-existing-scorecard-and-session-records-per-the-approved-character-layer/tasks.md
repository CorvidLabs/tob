---
change: tob-agent-status-renders-character-panels-from-existing-scorecard-and-session-records-per-the-approved-character-layer
artifact: tasks
---

# Tasks

- [ ] T1 `Character.swift`: tolerant `ScorecardRow` decoder (null/absent/extra
      score fields; the committed extract and the full bakeoff shape both
      decode)
- [ ] T2 `CharacterState` computation: v0 awards (completion 40 with the
      chough ≥ 50 stand-in, reviewer 15), xp, level formula with the
      `max(0, ·)` clamp, `xp_next`
- [ ] T3 skills (bands + <3-row cap with `capped, n=` annotation), stats and
      per-stat provenance lists, sources (paths + row counts), computed
      timestamp
- [ ] T4 party resolution over quest store records (2+ distinct assigned
      workers; character ↔ worker mapping; `party: none`)
- [ ] T5 renderer: roster line (name, Lv, xp bar, party) and `--panel` full
      sheet (skills bars, stats + provenance, party, log) per design §5
      layout, box-drawing + glyphs
- [ ] T6 ASCII fallback render (non-UTF-8 locale → `+`/`-`/`|`, no emoji)
- [ ] T7 read-only stored-block check: drift or stale `computed:` timestamp →
      ⚠ marker; never writes `~/.local/share/tob/characters/`
- [ ] T8 `agent status` command in `Tob.swift` (`--panel`, `--json`,
      `--scorecard`), TOB-6 error exits (unknown panel name, missing
      scorecard)
- [ ] T9 tests per testing.md, including the real-path test over the real
      scorecard file asserting the design appendix numbers
- [ ] T10 core module `files:` front matter (core.spec.md) + docs: design
      §8 status note, README command reference, changelog.d entry
