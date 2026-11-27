---
change: image-3d-restyle-finds-its-own-binary-via-bundle-main-executableurl-and-probes-comfyui-before-the-restyle
artifact: plan
---

# Plan

## Approach

Two surgical edits in `Sources/tob/Image3D.swift`, no API or data changes:

1. `restyleImage` (Image3D.swift:178-202): add an internal helper
   `tobExecutablePath() -> String` returning
   `Bundle.main.executableURL?.path ?? CommandLine.arguments[0]` and use it
   instead of `URL(fileURLWithPath: CommandLine.arguments[0])`. The fallback
   only engages where the bundle carries no executable (never in a CLI run).
2. `run()` (Image3D.swift:75-91): move the existing ComfyUI probe block
   (`baseURL`, `ComfyUIClient`, `systemStats()` do/catch) from after the
   restyle block to before it — i.e. right after the image-type check and
   before `restyleTempDir` is created. The restyle block then runs only
   against a live server.

## Out of scope

- The stderr-vs-stdout move of the isn't-running line (quest q-6-5 owns it).
- The `specs/image` "announced for later" drift and the core-vs-image module
  ownership question (flagged for the approver; not decided here).
- `tob image generate` (Tob.swift) — already probes correctly.
- Any ComfyUI client or workflow change.

## Steps

1. Add `tobExecutablePath()` in Image3D.swift; call it from `restyleImage`.
2. Move the probe block ahead of the restyle block in `run()`.
3. New `Tests/TobKitTests/Image3DTests.swift` (see testing.md).
4. `swift build && swift test` green; `fledge run fmt/test/lint`.
5. Changelog entry `changelog.d/2026-11-25-<change-id>.md`; docs pass (see
   docs.md).

## Risks

- Probe-first changes the failure order for `--restyle` with a down server:
  intended, and strictly faster. No behaviour change when the server is up.
- Under `swift test`, `Bundle.main` is the xctest runner: the R2 test must
  assert identity with `Bundle.main.executableURL`, not "this is the tob
  binary".
- `change check` path verification against the redacted affected_path entry:
  if it refuses the literal, un-redact in the native record at check time
  (local handling, per the seats-harness precedent) and note it.

## Constraints consulted

- TOB-6 (fail fast, plain message) — probe before expensive work.
- TOB-9 (real-path tests) — the test drives the `Image3D` command handler the
  way the CLI really calls it, with a dead server port, no mock server.
- TOB-2/TOB-5 — no new I/O, no network beyond the existing local probe.
- Core spec "Loud failures" constraint and "Shared files" note (Tob.swift also
  holds image structs; Image3D.swift is owned by the image spec — flagged).
