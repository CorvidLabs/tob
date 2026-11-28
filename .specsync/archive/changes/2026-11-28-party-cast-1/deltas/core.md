# Delta — core

party-cast-1: characters read their roster from the user's seats config;
roles + party file + cast + the tob agent driving surface + a records-fed XP
slice land (work-plan Tracks B and C).

## Modified

### REQUIREMENT REQ-core-27

`tob agent status` SHALL render the character panel: one line per character
from the user's seats config (`~/.config/tob/seats.toml`, `TOB_SEATS`
override) with name, level, XP bar (`<xp>/<xp_next> xp`) and party line,
stating the computed sources (scorecard path + row count); a character with
no evidence rows renders an honest empty sheet at level 0 with n/a stats and
is not an error. The roster SHALL NOT be hard-coded: no built-in model list
or sample scorecard exists; a missing or empty config yields an empty roster
plus a plain pointer to the documented seats format. `--panel <name>` SHALL
render the full sheet per design §5 and §11.5: skills bars in fixed order
(`code`, `review`, `process`, `writing`, `testing`; zero skills rendered,
capped skills annotated), stats with their row-level provenance lines (one
line per stat with a non-empty citation list, in stat order, then a
`tasks_completed` line when it has citations), party, log — with the design's
box-drawing (`├─`/`└─`), `█`/`░` bars, and character glyphs. The stats line
SHALL render `tests <pct>%` when `test_pass_rate` has evidence and `tests
n/a` otherwise. `--profile <path>` SHALL read the `character_config:` block
from that profile's front matter (design §11.1) and drive the computation
(level curve, base, award values); a missing profile is a plain error naming
the path, and an invalid config is a plain error naming the bad value. When
the terminal is not UTF-8, the render SHALL degrade to plain ASCII
(`+`/`-`/`|`, no emoji), and `--ascii` SHALL force it. The command SHALL
state its computed sources and SHALL be read-only: it SHALL NOT create or
modify anything under `~/.local/share/tob/characters/` in v0, and a stored
block that differs from the fresh computation or carries a `computed:`
timestamp older than the newest evidence row SHALL render a ⚠ marker next to
the panel. The party line SHALL come from the tob party store (read-only):
the party a character belongs to is the cast party whose seat reference
names that character; if no cast party includes the character the line SHALL
read `party: none`. `--json` SHALL print one sorted-key JSON object with,
per character: name, model id, level, xp, xp_next, skills with row counts,
stats with their provenance citation lists, `tasks_completed` with its
citation list, party, sources (paths + row counts), and the computed
timestamp. An unknown `--panel` name and a missing or unreadable scorecard
file SHALL exit non-zero with a plain message naming the problem and the next
action. Satisfies TOB-1, TOB-2, TOB-6, and TOB-8.

Acceptance Criteria:
- With a seats config naming three seats, the panel renders exactly those
  three characters (config order), not a built-in list.
- With `TOB_SEATS` pointing at a missing file, the roster is empty and the
  output names the documented config path — no sample roster, no crash.
- A configured seat with no evidence renders level 0, n/a stats, honest
  empty sheet (pinned by test).
