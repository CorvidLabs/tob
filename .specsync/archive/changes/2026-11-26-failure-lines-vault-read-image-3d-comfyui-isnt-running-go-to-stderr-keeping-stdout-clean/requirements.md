---
change: failure-lines-vault-read-image-3d-comfyui-isnt-running-go-to-stderr-keeping-stdout-clean
artifact: requirements
---

# Requirements

R1 (vault read): `tob vault read` SHALL write its `✗` failure line (note
not readable) to the terminal's stderr and exit 1; stdout SHALL stay empty
on failure. A successful read prints the note body on stdout exactly as
before.

R2 (image 3d): `tob image 3d` SHALL write the
`ComfyUI isn't running at <base url>; start it in the comfyui terminal`
line to the terminal's stderr and exit 1 (message text and exit code
unchanged).

R3 (no change elsewhere): success output of both commands and the
`image generate` ComfyUI-down line (already stderr) are unchanged.
