# Delta — core

## ADDED

### REQUIREMENT REQ-core-18

`tob quest` SHALL store one goal per quest under `TOB_QUESTS` (default `~/.tob/quests`). Subcommands are `new`, `side`, `sub`, `list`, `handoff`, `loop`, `log`, `done`, and `sub-done`. A side quest SHALL NOT change any other quest. `loop` SHALL print the goal and the open subquests until the quest is done, and SHALL NOT start an agent. A subquest records its worker as `qwen`, `flint`, or `none`. Satisfies TOB-1, TOB-2, and TOB-8.

Acceptance Criteria:
- `tob quest side` creates a second record and leaves the first quest's goal and status unchanged.
- `tob quest loop` prints `GOAL` or `SIDE` and each open subquest, and does not start a process.
- An unknown id exits non-zero with a plain message.
