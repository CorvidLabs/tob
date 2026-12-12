---
change: remove-the-duplicate-context-pi-extension-delete-pi-extensions-context-usage-ts-tob-22-and-drop-it-from-fledge-toml-s
artifact: tasks
---

# Tasks

- [x] T1: delete the installed duplicate `~/.pi/agent/extensions/context-usage.ts` (done 2026-12-12, before this change package).
- [x] T2: capture TOB-22 in `hi/tob.md` and bind it via `chough checkpoint --criterion TOB-22`.
- [x] T3: write `deltas/pi.md` (remove REQ-pi-7; modify intro and install-path constraint).
- [x] T4: apply the delta to `specs/pi/requirements.md` and `specs/pi/testing.md`.
- [x] T5: delete `pi-extensions/context-usage.ts`.
- [x] T6: edit `fledge.toml` install task (copy `tob.ts` and `omlx-status.ts` only).
- [x] T7: drop the file from `specs/pi/pi.spec.md` `files:` frontmatter.
- [x] T8: verify — `specsync check --spec pi`, `fledge run test-pi`, `rg context-usage` sweep.
