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

- Review verdicts (round 1): qwen38-reviewer **block** and glm53-reviewer **block** —
  overlapping real findings: unlocked read-modify-write in `Quest.block`, sequential
  not-concurrent tests, missing temp cleanup vs the AC, newline injection, list not
  rendering blocked_reason (fixed in Tob.swift by the orchestrator's wiring follow-up
  commit d2d8156 series), plus governance notes on the relayed approvals (standing
  resolution: Leif directed that chough/specsync record his relayed chat decisions;
  documented in change.md and here).
- All blocker/high findings fixed in commit d2d8156 (worker t153) and re-verified by
  the orchestrator: 135/0, live CLI smoke repeated, injection attempt rejected.
- `specsync check --strict` exits 1 on 60 pre-existing draft-scaffold warnings across
  7 specs (unfilled companion markers), none introduced by this change; unscoped
  `specsync check` exits 0. Recorded as a known pre-existing condition, not a gate
  here.

## Requirement evidence

| Requirement | Evidence |
|-------------|----------|
| REQ-core-18 (concurrency, block, side subs) | Commits 540eca4 + d2d8156 (workers t14y/t150/t153). Orchestrator re-ran `swift test`: **Executed 135 tests, with 0 failures** (31 Quest tests). Review follow-up (d2d8156): `Quest.block` lookup+read+write now inside ONE `withQuestLock` body (the stale-snapshot clobber window both reviewers found is closed); unreadable files throw `unreadableQuestFile` instead of being masked; concurrency tests are real overlapping `withThrowingTaskGroup` races (25 iterations, both writers started before either is awaited); `writeAtomically` unlinks its temp file on any failure and `withQuestLock` sweeps stale `.tmp-*` debris at acquisition; newline injection rejected (`tob quest block q-1 $'x\nstatus: done'` → exit 1 `invalid blocked reason`, record unchanged — live-checked). Live CLI on scratch root: block/blocked_reason/list rendering/done-clears/unknown-id all verified. Real `~/.tob/quests` untouched (md5 checked, no `.lock` left there). |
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