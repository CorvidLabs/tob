# Lesson bundle: reconcile-q21-dogfood-with-main-for-0-8-0

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Reconcile q21-dogfood with main for 0.8.0
- **Kind**: Feature
- **Specs**: core
- **Paths**: README.md, Sources/tob/Commands/Harness.swift, Sources/TobKit/TobKit.swift, specs/core/core.spec.md, specs/core/requirements.md, specs/daemon/requirements.md, Tests/TobKitTests/DaemonTests.swift, Tests/TobKitTests/TobCommandTests.swift
- **Acceptance**: origin/main b27f6fb6 is an ancestor of q21-dogfood (git merge-base --is-ancestor exits 0); all five q-21 fixes survive (seat list honors TOB_SEATS/TOB_CONFIG_HOME, up status prints DaemonError's plain message non-zero, vault init git-inits or sync says so, daemon status keeps JOB/SEAT/state columns, README rows for up/update/morning-lessons); README seat shape names runtime, model, provider, harness per REQ-core-25; no raw hc passthrough in tob's surface; swift test full suite exits 0; installed binary reports 0.8.0

## Evidence

- Verification commit: `0aafbae8bd80993f2c41349efa830a265da481f3`
- Base commit: `d8c1dff9289c3d1227298ce95724abdae11822ee`
- Verified by: `specsync check --spec core --spec daemon`

## From the change's context.md

# Context

The 2026-12-21 tob audit (Leif-aligned, relayed by t1x6 to the platform seat) found the installed tob 0.7.0 (`main` b27f6fb6) lacks the five q-21 dogfood fixes, which live only on the local `q21-dogfood` branch — and that branch lacks main's hc retirement (#158), `tob task` verbs, and the new agent observation/control verbs (#157). The audit orders a reconcile, a README seat-shape `runtime` field (REQ-core-25 already mandates it; the README omits it), a rebuild/install as 0.8.0, and closing q-21. Registered as q-24-6; blocks q-24-4 (ship tob 0.8).

Constraints a mid-flight session needs: this is a Chough repo — no product edit before the scope gate opens and Leif approves in chat; the worker runs in this same checkout (`/Users/tob/Development/_tob`, branch `q21-dogfood`) after the records commit; conflict resolution must preserve both main's new verbs and the five q-21 fixes (the acceptance criteria enumerate both). Seven files are touched on both sides of the merge, so real conflicts are expected.

## From the change's design.md

# Design

No visual change — no new UI. The design is the merge strategy:

- Direction: `git merge origin/main` into `q21-dogfood`, so the branch keeps its history and gains main's. Conflict rule: take main's structure (retired `hc` passthrough, `tob task` verbs, agent verbs), re-apply each q-21 fix on top (they are small, well-pinned behaviors).
- The README seat-shape `runtime` field is a one-field documentation addition matching REQ-core-25's field list.
- Version: single constant `TobKit.version` bumped to "0.8.0" so the CLI, SelfUpdate, and the version pin agree.
- Install: release build → `~/.local/bin/tob`; no launchd/config changes.

## From the change's testing.md

# Testing

- Full suite: `swift test` exits 0 on the reconciled tree (existing pins cover the q-21 fixes: seat-list override, up-status wording, vault init, daemon-status columns, README rows; TC-core-version-single-constant covers the 0.8.0 bump).
- Reconcile pins: `git merge-base --is-ancestor origin/main HEAD` exits 0; `grep -c '"flint'`-style surface checks: no `tob hc` in help output.
- README pin: the seat-shape section names `runtime`, `model`, `provider`, `harness` (REQ-core-25).
- Live smoke on the installed 0.8.0 binary: `tob --version`, `tob agent status`, `tob quest list`, `tob providers test omlx`.

## Where these lessons go

- `specs/core/context.md`
