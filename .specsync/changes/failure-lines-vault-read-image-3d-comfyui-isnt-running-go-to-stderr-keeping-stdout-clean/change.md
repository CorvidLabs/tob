---
id: failure-lines-vault-read-image-3d-comfyui-isnt-running-go-to-stderr-keeping-stdout-clean
state: verifying
type: feature
base_commit: 2af7bbe75c80cdad601ad409a68d63edac4d7939
---

# Failure lines (vault read, image 3d ComfyUI-isnt-running) go to stderr, keeping stdout clean

## Intent

Failure lines (vault read, image 3d ComfyUI-isnt-running) go to stderr, keeping stdout clean

## Affected Canonical Specs

- `core`

## Acceptance Criteria

- a) 'tob vault read <missing note>' exits 1 with the existing '✗ note read failed …' line on STDERR and empty stdout (real-path test on VaultRead with a temp TOB_VAULT root; new captureStderr helper). b) 'tob image 3d <img>' against an unreachable server exits 1 with the existing 'ComfyUI isn't running at …' line on STDERR and not on stdout (real-path test on the Image3D handler with a dead --server port and a real temp PNG). c) Old input still passes: successful 'tob vault read' prints the note body on stdout unchanged, and 'tob image generate' ComfyUI-down line (already stderr) is untouched. Satisfies TOB-2 (stable stdout for shell agents).

## No-spec Rationale

Not applicable
