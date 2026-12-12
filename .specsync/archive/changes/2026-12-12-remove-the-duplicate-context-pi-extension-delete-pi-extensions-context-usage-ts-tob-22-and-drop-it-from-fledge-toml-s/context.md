---
change: remove-the-duplicate-context-pi-extension-delete-pi-extensions-context-usage-ts-tob-22-and-drop-it-from-fledge-toml-s
artifact: context
---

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
