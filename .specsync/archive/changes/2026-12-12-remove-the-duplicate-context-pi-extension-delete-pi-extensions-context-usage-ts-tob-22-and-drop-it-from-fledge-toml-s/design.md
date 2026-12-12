---
change: remove-the-duplicate-context-pi-extension-delete-pi-extensions-context-usage-ts-tob-22-and-drop-it-from-fledge-toml-s
artifact: design
---

# Design

No design surface: this change deletes a standalone extension file and edits
one install-task line. The extension has no imports from other repo code
(`tob.test.ts` covers `tob.ts` only), no shared helpers, and no runtime
interaction with the remaining extensions. The design decision is purely
which `/context` provider survives — `pi-context-view`, chosen by Leif — and
where the spec records that decision (one sentence in the `pi` module intro
so the gap is deliberate).
