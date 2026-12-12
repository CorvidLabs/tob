---
change: remove-the-duplicate-context-pi-extension-delete-pi-extensions-context-usage-ts-tob-22-and-drop-it-from-fledge-toml-s
artifact: requirements
---

# Requirements

TOB-22: Inside Pi there is exactly one `/context` command.

- The repo stops shipping the `context-usage.ts` extension: the file is
  deleted and `fledge run install` copies only `tob.ts` and `omlx-status.ts`
  into the Pi extensions directory.
- The `pi` spec drops REQ-pi-7 (`/context` and `/usage`) and every reference
  to `context-usage.ts` (intro paragraph, install-path constraint, testing
  coverage rows, `pi.spec.md` files list).
- The `/context` Pi users get comes from the `pi-context-view` package, which
  this repo neither ships nor specs — the spec says so in one sentence so the
  absence is deliberate, not an oversight.
- No other extension, command, or tob CLI behavior changes.
