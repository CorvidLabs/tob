---
change: remove-the-duplicate-context-pi-extension-delete-pi-extensions-context-usage-ts-tob-22-and-drop-it-from-fledge-toml-s
artifact: testing
---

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
