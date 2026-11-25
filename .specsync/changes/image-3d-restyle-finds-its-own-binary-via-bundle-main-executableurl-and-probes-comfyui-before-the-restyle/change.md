---
id: image-3d-restyle-finds-its-own-binary-via-bundle-main-executableurl-and-probes-comfyui-before-the-restyle
state: verifying
type: feature
base_commit: 4f2dfd76e7467ee80cf91269dd49c39b3c554d4c
---

# Image 3d --restyle finds its own binary via Bundle.main.executableURL and probes ComfyUI before the restyle

## Intent

image 3d --restyle finds its own binary via Bundle.main.executableURL and probes ComfyUI before the restyle

## Affected Canonical Specs

- `core`

## Acceptance Criteria

- With --restyle and ComfyUI down: 'tob image 3d <img> --restyle <desc>' exits 1 with the 'ComfyUI isn't running' line BEFORE any restyle render starts — no 'image generate' subprocess spawned, no tob-restyle-* temp dir created (real-path test on the command handler). The restyle subprocess runs this binary's own executable as resolved by Bundle.main.executableURL, not CommandLine.arguments[0] (unit test on the executable-resolution helper the command uses). Runs without --restyle and a live-server run are unchanged (existing behaviour kept green).

## No-spec Rationale

Not applicable
