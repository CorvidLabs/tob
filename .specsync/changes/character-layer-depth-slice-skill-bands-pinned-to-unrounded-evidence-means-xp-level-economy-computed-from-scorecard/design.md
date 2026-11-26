---
change: character-layer-depth-slice-skill-bands-pinned-to-unrounded-evidence-means-xp-level-economy-computed-from-scorecard
artifact: design
---

# Design

No new visuals: the sheet layout is the approved design's appendix render,
now fixed byte-for-byte in `docs/DESIGN-character-layer.md` §11.5 (written
design-first). This artifact records the render contract the code and the
golden test share.

## Layout

Four lines per sheet; the default glyph set is box-drawing + blocks,
`--ascii` swaps the four structural glyphs (`├─` → `+--`, `└─` → `\--`,
`█` → `#`, `░` → `.`) and keeps everything else:

1. Header: `<NAME>` (uppercased directory name) + ` Lv <level> ·
   <xp>/<xp_next> xp`; the left field is padded to 44 characters, then
   `<author_model> · <family>` (whichever of the two the profile carries).
2. `├─ skills   ` + the non-zero skills, level-descending (canonical order
   `code, review, process, writing, testing` breaks ties), each as
   `<skill> <5 blocks> <level>` (blocks: `level` filled, `5 − level`
   empty), joined by ` · `, capped skills annotated `(capped, n=<count>)`.
3. `├─ stats    review-accuracy <pct>% · tests <n/a | pct>% ·
   gate-discipline <n/a (no recorded violations) | value>` — the stats
   line shows these three (the design §5 sample); the full stat set rides
   in `--json`. `<pct>%` is the two-decimal stat multiplied by 100 and
   rounded (0.60 → `60%`).
4. `└─ log      <rows> scored rows · <completions> completion(s) ·
   <tool_errors> tool errors` over the window (the sheet's log line is the
   deterministic window summary; the narrative "round-1: …" style of the
   appendix is a human edit, not a computed field).

Skill bars render `<level>█` + `<5 − level>░` (level 0 never renders —
omitted from the line). One-line roster output for `tob agent status`
without `--panel` is the header line plus a short skill summary, one line
per character (the design §5 "one line per character" rule).

## Front-matter shape

Line-oriented (the existing profiles are not strict YAML): top-level
`key: value` lines pass through untouched; `character_config:` and
`character:` are indented `key: value` blocks (two spaces per level, the
profile convention), parsed into typed values (`level_curve.curve` string,
`level_curve.base` int, `xp_awards.*` ints, `character.level/xp/xp_next`
ints, `character.computed` string, `skills`/`stats`/`provenance` as
name → int/decimal/[citations] maps; stats values may be `null`). The
emitter writes them back in a fixed key order with the same indentation,
so parse → emit is byte-identical for any block it can parse. Unknown
keys inside the two blocks are a plain validation error (loud failure),
because a typo'd config must not silently fall back to defaults.
