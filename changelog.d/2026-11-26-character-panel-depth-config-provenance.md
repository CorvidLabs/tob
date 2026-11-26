# 2026-11-26 — character panel depth: config-driven economy, row-level provenance, golden panel

`tob agent status` gains a depth slice on the merged character-panel v0
(quest q-10): the level curve and XP award values are now configurable in
the profile front-matter `character_config:` block (design §11.1/§11.2,
exposed by `--profile <path>` — defaults reproduce v0 exactly), every stat
carries row-level provenance citations (`scorecard:<file>:<row>:<ts>`,
empty list = unknown) instead of the scorecard path alone, `test_pass_rate`
is computed from evidence rows when they carry the field (null without
evidence, as before), and the profile `character:`/`character_config:`
blocks parse and re-emit with a byte-stable round-trip. The panel renders
one provenance line per stat (then `tasks_completed`), the stats line shows
`tests <pct>%` when there is test evidence, and `--json` adds
`tasksCompleted` with its citation list.

Covered by 14 new `CharacterTests` (unrounded band boundaries 49.9/64.9/
74.9/89.9 and rounding traps through compute, level-curve boundaries
0/99/100/399/400/899/900/10000 + base 25 + plain config errors, award
config on the real extract 85/130/125, exact row citations, front-matter
round-trip idempotency + malformed-block refusals, golden panel default
and ASCII, `--profile` real-path with temp profiles, v0-era stored-block
leniency) plus real-path runs of the built CLI (roster, `--profile`
driving the computation, missing-profile and invalid-config plain errors,
exit 1).

Review fix round (iteration 2, both GLM second-family mediums): quoted
front-matter scalars now unescape on parse, so a value containing a
double-quote and a backslash round-trips byte-stably instead of growing
per cycle (the byte-stable criterion now holds for every parseable text);
the case files' literal project name is restored (an earlier redaction
pass had corrupted their paths and steps) and all cases re-ran green;
the level math is total on out-of-contract input, `CharacterConfig`
decoding routes through the validating init, and the `character:`
sub-sections are strict (canonical names only, duplicates refused).
Suite: 199 tests, 0 failures; 5/5 Chough cases passed.
