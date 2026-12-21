# Delta — specs/core — reconcile-q21-dogfood-with-main-for-0-8-0

## Modified

### REQUIREMENT REQ-core-25

Modified: README.md SHALL document the seat shape with all four fields REQ-core-25 requires — `runtime`, `model`, `provider`, `harness` — so user-facing docs match the contract (the requirement text in specs/core/requirements.md is unchanged).

Acceptance Criteria:
- The README seat-shape section names all four fields (`runtime`, `model`, `provider`, `harness`).
- `swift test` exits 0 on the reconciled tree, including the REQ-core-25 pins.
- `git merge-base --is-ancestor origin/main HEAD` exits 0.

### SPEC SECTION Merge-carried spec updates from main b27f6fb6

The reconcile merge carries main's spec evolution (hc retirement #158, `tob task` verbs, agent observation/control verbs #157) into the branch. These spec updates were approved and shipped with 0.7.0 on main; this change introduces no new requirement and deletes none. All five q-21 dogfood fixes and their requirement coverage must survive the merge intact.

Acceptance hooks: README seat-shape section names all four fields; `swift test` full suite exits 0; `git merge-base --is-ancestor origin/main HEAD` exits 0.