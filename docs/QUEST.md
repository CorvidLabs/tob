# Tob quests

`tob quest` keeps one goal per quest, with side quests beside it and subquests that let one agent reset its context and resume.

## Running

- `tob quest new "<goal>"` — create a quest with the given goal; prints its id, e.g. `q-1`.
- `tob quest side "<goal>"` — create a side quest; prints its id. A side quest does not change any other quest.
- `tob quest sub <quest-id> <goal> [--worker qwen|flint|none]` — add a subquest to a quest; prints its id, e.g. `q-1-1`.
- `tob quest loop <quest-id>` — print the goal and open subquests until the quest is done.

## Loop

`tob quest loop <quest-id>` prints the goal (`GOAL <id> <goal>`, or `SIDE <id> <goal>` for a side quest) and the open subquests, then stops when the quest is done. It does not start an agent.

## Records

Quest records live under `TOB_QUESTS`, default `~/.tob/quests`.
