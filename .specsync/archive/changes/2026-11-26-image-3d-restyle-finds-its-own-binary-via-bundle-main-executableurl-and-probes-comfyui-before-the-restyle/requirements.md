---
change: image-3d-restyle-finds-its-own-binary-via-bundle-main-executableurl-and-probes-comfyui-before-the-restyle
artifact: requirements
---

# Requirements

R1 (probe before restyle): `tob image 3d <img> --restyle "<desc>"` SHALL probe
ComfyUI (`GET /system_stats`) before starting the restyle render. When the
server is unreachable, the command SHALL exit 1 with the existing
`ComfyUI isn't running at <base url>; start it in the comfyui terminal` line
without spawning the `image generate` subprocess and without creating the
`tob-restyle-*` temp directory. The `--server` override applies to this probe.

R2 (self-location): the restyle subprocess SHALL run this binary's own
executable as resolved by `Bundle.main.executableURL`, never the raw
`CommandLine.arguments[0]` invocation string.

R3 (no change elsewhere): runs without `--restyle`, and the upload → queue →
poll → download flow against a reachable server, SHALL behave exactly as
before.

Record note: `affected_paths` stores the Image3D source file redacted
(`<redacted:path>Sources/<redacted:host-name>/Image3D.swift`); the real path
is `Sources/tob/Image3D.swift` (host-name collision, seats-harness precedent).
