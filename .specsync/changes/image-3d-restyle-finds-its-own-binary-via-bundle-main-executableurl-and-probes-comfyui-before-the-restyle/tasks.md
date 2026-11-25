---
change: image-3d-restyle-finds-its-own-binary-via-bundle-main-executableurl-and-probes-comfyui-before-the-restyle
artifact: tasks
---

# Tasks

- [x] T1: `Sources/tob/Image3D.swift` — add `tobExecutablePath()`
      (`Bundle.main.executableURL?.path ?? CommandLine.arguments[0]`), use it
      in `restyleImage`; move the ComfyUI probe block before the restyle block
      in `run()`.
- [x] T2: `Tests/TobKitTests/Image3DTests.swift` — real-path command test
      (down server + `--restyle` ⇒ probe failure before any restyle) and the
      executable-resolution unit test.
- [x] T3: `swift build && swift test` green; `fledge run fmt`, `fledge run
      test`, `fledge run lint`.
- [x] T4: changelog entry `changelog.d/2026-11-25-<change-id>.md`; docs pass
      per docs.md.

Human gates (plain text, not tasks):
- Scope approval of this change (definition gate) — held at plan.
- Implementation review at accept — held after `change check`.
