---
change: failure-lines-vault-read-image-3d-comfyui-isnt-running-go-to-stderr-keeping-stdout-clean
artifact: tasks
---

# Tasks

- [ ] T1: `Sources/tob/Tob.swift` — VaultRead `✗` line to stderr.
- [ ] T2: `Sources/tob/Image3D.swift` — ComfyUI isn't-running line to
      stderr.
- [ ] T3: `Tests/TobKitTests/TobCommandTests.swift` — captureStderr helper
      + the four tests (two new, two regression).
- [ ] T4: `swift build && swift test` green; `fledge run fmt`, `fledge run
      test`, `fledge run lint`; changelog entry
      `changelog.d/2026-11-25-<change-id>.md`.

Human gates (plain text, not tasks):
- Scope approval of this change (definition gate) — held at plan.
- Implementation review at accept — held after `change check`.
