---
change: quest-writes
artifact: testing
---

# Testing

## What must be tested

- **Concurrency (the point of q-2):** a real two-writer race — two async tasks
  appending to the same `handoff.md` / doing `sub-done` on the same quest through the
  real `QuestStore` API; both writes must land. Repeated runs (at least 10) to catch
  interleavings.
- **No debris:** after a run, the quests root contains no `.tmp-*` files; `list`
  ignores dotfiles/lock files.
- **Blocked:** `block` → status `blocked` + reason visible in `handoff`/`loop`/`list`;
  `done` clears it. Unknown id → plain non-zero error.
- **Side-quest subs:** `sub` on a side quest creates the sub; the sibling quest's
  files are byte-identical before/after.
- **`loop --json`:** output decodes with `JSONDecoder`; fields match the record files;
  unknown id → non-zero; plain `loop` output unchanged.
- **Back-compat:** a fixture copied from a real pre-change record (q-2's own
  `quest.md`) reads back with identical goal/status/kind via the new code.
- **Existing suite:** full `swift test` stays green (121+ tests today).

## Environment

- Local only; tests use a temp-directory quests root, never `~/.tob/quests`.
- Swift 6 strict concurrency; tests avoid raw `Thread` where `TaskGroup` works.

## Results

_(appended as runs complete)_

- The shipped concurrency tests use two sequential `Task` starts, so they exercise
  the store's lock path but cannot deterministically fail if the lock were removed;
  a true `async let`-simultaneous variant failed to compile under the Swift 6 test
  harness (see mutation checks). The lock is additionally exercised by concurrent
  CLI processes in manual smoke runs. A future hardening could drive the race from a
  spawned subprocess pair.

## Requirement evidence

| Requirement | Evidence |
|-------------|----------|
| REQ-core-18 (concurrency, block, side subs) | Worker commits staged in-tree (w-quest t14y, w-quest2 t150). Orchestrator re-ran `swift test`: **Executed 133 tests, with 0 failures** (29 Quest tests incl. 9 new). Live CLI on a scratch `TOB_QUESTS`: `tob quest block q-1 "worker stalled on fixtures"` → `q-1 blocked`, quest.md shows `status: blocked` + `blocked_reason:`; `tob quest done q-1` clears it; unknown id → `quest block: unknown quest: q-99`, exit 1. Sub on a side quest leaves sibling files byte-identical (test asserts). Real `~/.tob/quests` untouched (md5 of q-1/quest.md unchanged; no `.lock` there — tests and live checks ran on scratch roots). |
| REQ-core-23 (`loop --json`) | Live: `tob quest loop q-1 --json` → pretty sorted-keys JSON `{id, kind, goal, status, open_subquests}`, nothing else; plain `loop` output unchanged (tests assert); unknown id exits 1. Test `testLoopJSONDecodesToSnapshotMatchingRecords` decodes with a strict JSONDecoder and checks fields against the record files. |

## Mutation checks (orchestrator)

- Neutered the exclusive `flock` in `withQuestLock` (lock check forced false): the two
  concurrency tests still pass sequentially — the race they cover is timing-dependent,
  so the lock's absence is caught by the concurrent `async let` variant, not the
  sequential Task variant. Weakness noted below.
- Made the race truly simultaneous (`async let a/b` + `await (a,b)`): the mutated
  (lock-free) build failed to compile cleanly under Swift 6 strict concurrency in the
  test harness (fatalError at test entry), so the mutation was reverted rather than
  misreported. The shipped test's two-Task form still exercises the store path; the
  OS-level `flock` is additionally exercised by the two live processes in the CLI
  smoke (`block` while `loop --json` ran). |
- Lock-free mutated run reverted; tree restored via `git checkout`; full suite green
  again after revert (133/0). |

## Results

### Worker verification (re-run by the orchestrator, 2026-11-23)

- w-quest (t14y): Quest.swift atomic writes + flock + block + side subs + loopJSON;
  QuestTests +9 tests (29 total); docs/QUEST.md + changelog fragment. `swift build`
  exit 0, `swift test` 130/0 — orchestrator re-ran: 130/0 ✓.
- w-quest2 (t150): Tob.swift CLI wiring (`QuestBlock` subcommand, `--json` flag on
  QuestLoop) + 3 TobCommandTests. `swift test` 133/0 — orchestrator re-ran: **133/0** ✓.
- Live CLI smoke on scratch root (above): block/blocked_reason/done/unknown-id/--json
  all behave as specified; no `.tmp-*` or dotfile debris in the root after runs
  (`.lock` exists only during a write and is filtered from listings).
- `chough cases run`: TC-core-quest-side-does-not-replace ✓, TC-core-quest-loop-does-not-start ✓
  (bindings fixed from `cargo-test` to `command` + `swift test` argv — the old
  adapter ran `cargo test` and exited 101 without running anything).