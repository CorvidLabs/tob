# Lesson bundle: remove-the-duplicate-context-pi-extension-delete-pi-extensions-context-usage-ts-tob-22-and-drop-it-from-fledge-toml-s

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Remove the duplicate /context pi extension: delete pi-extensions/context-usage.ts (TOB-22) and drop it from fledge.toml's install task so pi-context-view is the single /context provider
- **Kind**: Feature
- **Specs**: pi
- **Paths**: pi-extensions/context-usage.ts, fledge.toml, specs/pi/requirements.md, specs/pi/testing.md, specs/pi/pi.spec.md, INTENT.md, hi/tob.md
- **Acceptance**: After the change: pi-extensions/context-usage.ts no longer exists in the repo; fledge.toml's install task copies only tob.ts and omlx-status.ts into the Pi extensions directory; specs/pi no longer contains REQ-pi-7 or references context-usage.ts (frontmatter files list included); the only /context in Pi comes from the pi-context-view package.

## Evidence

- Verification commit: `85add551c45a65b3f624db6c974082ae608498cb`
- Base commit: `8ba5024e95629b310e74fc037b786bf711651621`
- Verified by: `specsync check --spec pi`

## From the change's context.md

# Context

Two extensions on this machine register the same Pi `/context` command: the
in-repo `pi-extensions/context-usage.ts` (added 2026-11-21, installed by
`fledge run install`) and the third-party `pi-context-view` npm package
(listed in the user's Pi packages, which registers a richer `/context`
visualizer). Pi core ships no `/context`, so the collision is purely between
the two extensions; whichever loads last wins.

Leif noticed the duplicate on 2026-12-12 in pi chat, was shown the two sources
and the cleanup options, and answered "yes let's remove mine" — keep
`pi-context-view`, remove the in-repo extension. Captured as TOB-22
(`hi/tob.md`, bound via `chough checkpoint --criterion TOB-22`).

Constraints and prior knowledge:

- `specs/pi` REQ-pi-7 is the canonical contract for `/context` and `/usage`;
  removing the extension means removing REQ-pi-7 and its mentions (intro,
  Constraints install-path bullet, testing.md coverage rows, pi.spec.md
  `files:` frontmatter).
- Deltas cannot edit frontmatter, so the `pi.spec.md` files-list update is
  build work of this change (same pattern as the 2026-11-22 tob-vault change).
- CHANGELOG.md mentions the old three-extension install historically; history
  stays as written, no edit.
- The installed copy at `~/.pi/agent/extensions/context-usage.ts` was already
  deleted on 2026-12-12 before the repo work began.

## From the change's design.md

# Design

No design surface: this change deletes a standalone extension file and edits
one install-task line. The extension has no imports from other repo code
(`tob.test.ts` covers `tob.ts` only), no shared helpers, and no runtime
interaction with the remaining extensions. The design decision is purely
which `/context` provider survives — `pi-context-view`, chosen by Leif — and
where the spec records that decision (one sentence in the `pi` module intro
so the gap is deliberate).

## From the change's testing.md

# Testing

The change deletes an untested extension, so no new automated tests are
required (TOB-9 is not weakened: nothing loses coverage).

Verification for this change:

1. `specsync check --spec pi` — the canonical `pi` spec passes after the delta
   is applied (no dangling REQ-pi-7 references).
2. `fledge run test-pi` — the existing `tob.test.ts` suite stays green (it
   never covered `context-usage.ts`).
3. `rg -l context-usage` over the repo — only CHANGELOG history (past
   releases) and this change's own records under `.specsync/changes/` remain.
4. Manual: in Pi, `/context` autocompletes to the single `pi-context-view`
   command; `fledge run install` no longer places `context-usage.ts` into
   `~/.pi/agent/extensions/`.

Removed from `specs/pi/testing.md`: the REQ-pi-7 coverage rows and the
`/context` manual-QA checkbox (they belong to the deleted extension).

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-pi-7 | Removed: `git rm pi-extensions/context-usage.ts`; the delta materialized the removal into `specs/pi/requirements.md` (the REQ-pi-7 block is gone; `rg REQ-pi-7 specs/pi` finds only this change's history file); `specs/pi/pi.spec.md` files list no longer names it; `fledge.toml` install task copies `tob.ts` and `omlx-status.ts` only. AC proofs: `ls pi-extensions/` → omlx-status.ts, tob.test.ts, tob.ts; `rg -n context-usage specs/pi/` clean; repo-wide `rg -ln context-usage` returns only CHANGELOG history, the TOB-22 criterion, and this change's records. Single provider: the installed `~/.pi/agent/extensions/context-usage.ts` was deleted 2026-12-12 before this package; `pi-context-view` v0.10.0 remains in the user's Pi packages and registers `/context` (its `src/index.ts:163`). No regressions: `specsync check --spec pi` passed (1 passed, warnings pre-existing); `fledge run test-pi` green (fail 0, ~2.0s) |


## Evidence

After the change: pi-extensions/context-usage.ts no longer exists in the repo; fledge.toml's install task copies only tob.ts and omlx-status.ts into the Pi extensions directory; specs/pi no longer contains REQ-pi-7 or references context-usage.ts (frontmatter files list included); the only /context in Pi comes from the pi-context-view package. — proven by:

- AC1: `git rm pi-extensions/context-usage.ts` (staged deletion); `ls pi-extensions/`
  shows only `omlx-status.ts`, `tob.test.ts`, `tob.ts`. The `fledge.toml`
  install-task `cp` line now names `tob.ts` and `omlx-status.ts` only;
  `rg context-usage fledge.toml` is empty.
- AC2: the delta materialized the REQ-pi-7 removal into
  `specs/pi/requirements.md`; `rg -n "context-usage|REQ-pi-7"
  specs/pi/requirements.md specs/pi/testing.md specs/pi/pi.spec.md` is empty
  (only this change's own history file under `specs/pi/history/` names it);
  the `pi.spec.md` `files:` list no longer includes it.
- AC3: the installed duplicate `~/.pi/agent/extensions/context-usage.ts` was
  deleted 2026-12-12; `pi-context-view` v0.10.0 remains the only `/context`
  provider in the user's Pi packages (settings.json), registering the command
  at its `src/index.ts:163`.
- no regressions: `specsync check --spec pi` passed; `fledge run test-pi`
  green (fail 0).

## Where these lessons go

- `specs/pi/context.md`
