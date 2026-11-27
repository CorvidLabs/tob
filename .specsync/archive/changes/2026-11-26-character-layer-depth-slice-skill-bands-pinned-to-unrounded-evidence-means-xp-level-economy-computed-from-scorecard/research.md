# Research

## What v0 actually ships (read in this checkout, base `5d84dc9`)

`Sources/TobKit/Character.swift` (684 lines), `Sendable`, pure:

- `CharacterMath.band(forMean:)` — `nil` → 0; `< 50` → 1; `< 65` → 2; `< 75` → 3;
  `< 90` → 4; else 5. Operates on the **unrounded** mean; display rounding
  happens only in the renderer (`rounded1`).
- `CharacterMath.skillLevel(codes:rowCount:)` — 5 points + `n < 3` cap at 2.
- `CharacterMath.level(forXp:)` — `sqrt(max(0, xp) / 100)`; **base hard-coded**,
  no curve name, no config.
- `CharacterMath.rounded1` — one decimal, `NumberFormatter` (locale-dependent —
  see constraint below; v0 accepts it for display strings).
- `CharacterState` — name (= the character id), level, xp, xpNext
  (`100 * (level+1)^2`, hard-coded base), skills (5, fixed order
  code/review/process/writing/testing, each with `mean` for display, row
  count, capped flag, cap annotation), stats (4 — `test_pass_rate`,
  `gate_discipline`, `throughput_tok_s` hard-coded nil — each with
  `provenance: [String]`; `review_accuracy`'s provenance holds only
  `[scorecardPath]`), tasksCompleted (no provenance field yet), sources,
  computedAt.
- `CharacterCompute.state(character: Character, rows: [ScorecardRow],
  source: CharacterSource, now: Date = Date())` — **no config parameter**;
  awards hard-coded (worker row with chough ≥ 50 → 40, deduplicated per
  `task`; `reviewer` role row → 15); `test_pass_rate` stat hard-coded nil
  (the field only feeds the testing skill); level/xpNext via the
  base-100 math.
- `Character.seated` — a hard-coded static constant (glm53, qwen38, flint);
  v0 has **no profile or front-matter parsing at all** (no
  `agents/<model>/profile.md` loading; the design §2/§3 profile concept is
  not yet implemented). The depth slice adds it (config-only via
  `--profile`).
- `CharacterPanelJSON` — strict JSON for `--json`; entry keys: name,
  modelId, level, xp, xpNext, skills, stats, party, sources, computedAt.
- Rendering is **TobKit-side** (`CharacterPanelRenderer.panelLines` in
  `Character.swift`); the CLI only formats/errors:
  roster line `NAME Lv L · xp/next xp`; skills line in **fixed order**
  (code, review, process, writing, testing) with `█`/`░` bars, **zero
  skills rendered**, `(capped, n=<rows>)` annotation; stats line
  `review-accuracy 60% · tests n/a · gate-discipline n/a · throughput n/a`
  (percent = value × 100, **whole percent**, `%.0f`); one `provenance:`
  line (the review_accuracy citations joined); `party: <quest|none>`;
  log line = newest row's task; stale `⚠` line when the stored block
  differs. `asciiify` maps `├`/`└`→`+`, `─`→`-`, `│`→`|`, `█`→`#`,
  `░`→`.`, `⚔`→`F`, `🌑`→`Q`, `🔮`→`G`, `⚠`→`?`; **every other
  non-ASCII byte (including `·`) becomes `-`**.
- CLI surface (v0): `tob agent status [--panel NAME] [--scorecard PATH
  …] [--json] [--ascii]`; `--scorecard` is repeatable, default
  `<tob workspace>/docs/evidence/flint-scores.jsonl`. No profile/config
  option. Stored blocks: flat `$TOB_CHARACTERS/<id>.json` (default: the
  characters directory under the user's local share data, per the v0
  requirement text), read-only in v0.
- Cap deviation from spec: v0 sets `capped: false` for `process` and
  `testing` even though the v0 requirement caps **any** skill with <3
  scored rows; the depth aligns the code with the spec (no change on the
  committed extract: process n=14, testing n=0).
- `Tests/TobKitTests/CharacterTests.swift` (518 lines): `bandForMean`,
  `skillLevelCapped`, `levelForXp` (0/99/100/399/400/900/10000, negative
  clamp), `rounded1`, JSON decode, and the real-path panel test
  (`--panel flint` on the committed extract asserting FLINT Lv 0 85/100,
  skill levels, `review-accuracy 60%`, `provenance: <path>`, `party:
  none`, log line).

Depth gap against the task (q-10): config (curve/base/awards) — absent;
row-level citations — absent (path only; `tasks_completed` has no
provenance field at all); `test_pass_rate` from evidence — absent;
profile front-matter (`character`/`character_config` parse/emit) — absent
(no front-matter parsing exists in v0); unrounded-boundary and
rounding-trap pins — absent (v0 already bands on the unrounded mean and
carries a comment saying so — the gap is tests pinning it at 49.9/64.9/
74.9/89.9 and through compute); cap alignment for process/testing (code
vs spec); golden-panel test — a partial real-path test exists, no
exact-sheet golden.

## The leak guard blocks the literal CLI path on this host (chough bug)

Recorded bug: `.chough/bugs/2026-11-22-leak-guard-flags-the-repo-s-own-directory-name-in-declared.md`.
Observed again this session:

- `chough change answer <id> affected_paths …` **refuses** any argument
  containing the literal CLI entry path (`refused:leak`): the repo
  directory and file name match the host name. `--redact` rewrites it to
  `Sources/<redacted:host-name>/<redacted:host-name>.swift` before it is
  shown/stored, but the stored redacted entry does **not** satisfy the
  ownership matcher for the real path (verified: ready still reports the
  file outside the declared paths, with or without the `<redacted:path>`
  prefix form seen in an archived change's state).
- File names whose stem equals the host name (case-insensitively) are
  refused too (`Tob.swift` in a redacted entry); `TobKit` (a directory,
  not a stem match) passes.
- **Directory prefixes work**: declaring `Sources` (and other top
  directories) in `affected_paths` covers the changed files under them;
  `chough change ready` then exits 0 ("Nothing is missing"). This is the
  workaround used here; it over-declares (the machine's own Fix line after
  the base move required the v0/seats-harness files anyway).

Consequence: no future change on this host can declare the literal CLI
entry file through the chough CLI; use the `Sources` prefix and record it
in the change (as this one does).

## Level curve (unchanged from the earlier research)

- `level = floor(sqrt(xp / base))`, `xp_to_next = base * (level + 1)^2`,
  default `base = 100` — reproduces v0's hard-coded numbers exactly; only
  `sqrt` accepted in 1.0 (design §11.2: the curve is the one knob the
  config declares; the base is the other).
- Config lives in the profile front-matter `character_config:` block
  (design §11.1), read by the new `--profile` option; the compute API
  takes the config as a parameter with the v0 defaults, so old callers
  and old inputs are unchanged.
- Award values are also in `character_config:` (`xp_awards:`) so the
  economy is configurable without touching code; `completion_min_chough`
  stays the v0 stand-in for "the run reached done" (the ledger tie is
  post-1.0; the 10-minute chough row in the extract earns nothing under
  the default 50 — the design appendix calls this out).

## Scorecard facts (committed extract, verified by running the parser)

- 9 rows; reviewer rows 1, 2, 7 (review_accuracy 65/44/70); worker rows
  3 (chough 10), 4, 5, 8 (chough 60), 9; writer row 6.
- v0 compute on it: xp 85 (40 + 3×15), level 0, xp_next 100; skills
  code 4 (mean 86.6), review 2 (mean 59.67 over 3), process 4 (pooled
  mean 76.4 over 14: chough 2 + specsync 3 + gates_safety 9), writing 2
  capped (mean 90.0, n=2), testing 0.
- Depth expected on it: unchanged numerics; `review_accuracy` provenance
  = rows 1, 2, 7; `tasks_completed` provenance = row 8; `test_pass_rate`
  stays null with `[]` (no rows carry the field); the stats line still
  says `tests n/a`.

## Constraints confirmed

- Read-only: no file writes from `agent status`; the front-matter
  round-trip is in-memory (parse → emit → parse → emit idempotency).
- TOB-8: one command per job (the option, not a new subcommand).
- TOB-9: nulls are honest (no invented numbers); the roster/party/log
  never show verdicts or invented scores.
- ASCII-locale safety: the byte-<0x80 rule for `--ascii` (v0's existing
  `asciiify` contract, including `·` → `-`).
- No network.
- The v0 tests that assert the old provenance line (`provenance: <path>`)
  must be updated: the depth contract replaces the path-only line with
  row-level citations — that is the intended REQ-core-27 modification, and
  the v0 requirement text ("provenance list (scorecard path + rows)")
  already promised rows.
- `percent()` is whole-percent (`%.0f`); the `tests` stat uses the same
  helper, so a 0.725 test_pass_rate renders `tests 72%`.
