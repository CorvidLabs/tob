---
change: image-3d-restyle-finds-its-own-binary-via-bundle-main-executableurl-and-probes-comfyui-before-the-restyle
artifact: context
---

# Context

`Sources/tob/Image3D.swift` (real path; the `tob` component collides with this
machine's host name, so the affected_paths entry is stored redacted, per the
seats-harness record-note precedent, Leif's option-1 ruling 2026-11-25):

1. **Probe order.** `tob image 3d <img> --restyle "<desc>"` starts the restyle
   render (a subprocess `image generate --model qwen-image-2.1`, which takes
   minutes) and only afterwards probes ComfyUI (`GET /system_stats`,
   Image3D.swift:85-91). With ComfyUI down, the user waits for the whole
   restyle render to finish before learning the 3D step cannot run.
2. **Self-location.** The restyle subprocess resolves "this binary" from
   `CommandLine.arguments[0]` (Image3D.swift:181). That is the invocation
   string: relative (`tob` via PATH lookup it never ran), a symlink, or a
   shell-quoted path — not a reliably executable absolute path.
   `Bundle.main.executableURL` is the running executable's resolved absolute
   URL and the correct source.

Constraints: TOB-2 (stable non-interactive output), TOB-6 (fail fast with a
plain message), TOB-9 (test the real command path). No persisted data, no
network beyond the existing local ComfyUI endpoints.

Spec drift to flag (not fixed by this change): `specs/image/requirements.md`
still lists `tob image 3d` under Out of Scope as "announced for later; not
implemented", although the command exists and ships. Module ownership of this
behaviour (core vs image) is an open question for the approver — see the gate
note in `/tmp/reviews/q6-gates.md`.
