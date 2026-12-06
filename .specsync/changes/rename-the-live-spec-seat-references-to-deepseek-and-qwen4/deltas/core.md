## Modified

### REQUIREMENT REQ-core-2

`tob env` SHALL print the machine's local tooling environment: the `TobKit` name and
version (`TobKit 0.5.1`), the one-line environment summary (macOS version + hostname),
the workspace path (`~/Development/_tob`), the vault root (`~/Vault`, the `tob vault`
root, `TOB_VAULT` override), the paths of
the `chough`, `specsync`, and `hc` binaries, and the model-orchestra summary.

Acceptance Criteria:
- Output starts with `🍎 TobKit v0.5.1` followed by the environment summary.
- It prints the fixed canonical paths from `TobKit` (see REQ-core-10) and the orchestra
  block describing the three-model team (GLM-5.3-Flash, Qwen4-35B-A3B, DeepSeek
  V4.1 Flash Coder) on
  oMLX at `http://127.0.0.1:8000/v1`, including the retired-models note.
- The orchestra block's model names match the live seats' models and `tob omlx
  status`; the retired Qwen3.8-27B and Flint naming does not appear.
- It makes no network calls. Satisfies TOB-1, TOB-5.

### REQUIREMENT REQ-core-9

`tob guide` SHALL print a copy-pasteable reference. With no topic it lists the four topics
(`hi`, `specsync`, `chough`, `models`). Each topic page states that the corresponding
binary is run directly — `tob` does not forward `chough`, `specsync`, or `hi` — while
`tob status` and `tob doctor` still call them when building dashboards. `tob guide models`
prints the orchestra summary plus `tob hc run …` launch examples for the templates
(`deepseek-worker`, `qwen38-reviewer`, `deepseek-reviewer`, `glm53-reviewer`), the note that
Pi's subagent package is off, and a pointer to `tob omlx status` and `docs/MODELS.md`.

Acceptance Criteria:
- `tob guide models` output includes the three seated models and
  `http://127.0.0.1:8000/v1`.
- An unknown topic prints `Unknown topic: <t> (use hi | specsync | chough | models)`.
- No guide text claims that `tob` forwards chough, specsync, or hi. Satisfies TOB-1.

### REQUIREMENT REQ-core-18

`tob quest` SHALL store one goal per quest under `TOB_QUESTS` (default
`~/.tob/quests`). Subcommands are `new`, `side`, `sub`, `list`, `handoff`,
`loop`, `log`, `done`, `sub-done`, and `block`. Every write of a quest
record SHALL be atomic (write to a temp file, then rename over the target),
and any operation touching more than one record file SHALL hold an
exclusive lock on a lock file under `TOB_QUESTS` for the operation's
duration, so concurrent `tob quest` processes never lose a write. `sub`
SHALL work on a side quest as well as on a quest; a side quest still SHALL
NOT change any other quest. A quest or subquest SHALL carry status
`blocked` with a reason, set by `tob quest block <id> <reason>`, rendered
by `handoff`, `loop`, and `list`, and cleared by `done`/`sub-done`. `loop`
SHALL print the goal and the open subquests until the quest is done, and
SHALL NOT start an agent. A subquest records its worker as `qwen`, `deepseek`,
or `none`. `new` SHALL reject an empty goal — empty or whitespace-only —
as a plain usage error with a non-zero exit and SHALL NOT create a quest
record; a non-empty goal is stored exactly as given. `loop`'s
`--max-ticks` SHALL accept 0 or more: a value of 0 runs zero ticks (no tick
line printed, exit 0, quest status unchanged), and a value below 0 SHALL be
a plain usage error. Satisfies TOB-1, TOB-2, TOB-5, and TOB-8.

Acceptance Criteria:
- Two concurrent writers to the same quest record both land; no lost update.
- The quests root holds no `.tmp-*` debris after runs; listings ignore
  dotfiles.
- `tob quest block <id> <reason>` sets status `blocked` with the reason;
  `handoff`, `loop`, and `list` show it; `done`/`sub-done` clear it;
  unknown id exits non-zero with a plain message.
- `tob quest side` creates a second record and leaves the first quest's
  goal and status unchanged.
- `tob quest sub` works on a side quest; other quests' files are
  byte-identical.
- `tob quest loop` prints `GOAL` or `SIDE` and each open subquest, and does
  not start a process.
- Records written by previous versions read unchanged (no migration).
- `tob quest new ""` (and a whitespace-only goal) exits non-zero with a
  plain message and creates no record (pinned by a test).
- `tob quest loop <id> --max-ticks 0` prints no tick line, exits 0, and
  leaves the quest's status unchanged; `--max-ticks -1` is a plain usage
  error; `--max-ticks 1` on a waiting quest prints exactly one tick line
  (pinned by tests).
