---
change: failure-lines-vault-read-image-3d-comfyui-isnt-running-go-to-stderr-keeping-stdout-clean
artifact: plan
---

# Plan

## Approach

Two one-line stream moves, message text untouched:

1. `VaultRead.run()` (`Sources/tob/Tob.swift`):
   `print("✗ \(failure.message)")` →
   `FileHandle.standardError.write(Data("✗ \(failure.message)\n".utf8))` —
   the same pattern the sibling failure handlers already use.
2. `Image3D.run()` (`Sources/tob/Image3D.swift`, the probe catch):
   `print("ComfyUI isn't running at …")` →
   `FileHandle.standardError.write(Data(… + "\n".utf8))`, matching the
   `image generate` handler at Tob.swift:1068.

## Out of scope

- Generalising the rule to every command (e.g. `tob doctor`'s `✗` lines) —
  the task names vault read and the ComfyUI line only.
- Adopting the `ComfyUIClient.unavailableMessage(baseURL:)` helper in the
  two inline copies (separate tidy-up; keeps this change a pure stream move).
- `tob image generate` (already stderr).

## Steps

1. VaultRead stream move.
2. Image3D stream move.
3. Tests in `Tests/TobKitTests/TobCommandTests.swift` (new captureStderr
   helper; see testing.md).
4. `swift build && swift test`; `fledge run fmt/test/lint`; changelog entry.

## Risks

- Agents that grep stdout for these lines must switch to stderr — that is
  the point (stdout becomes clean data); announced in the changelog.
- Same-line overlap with quest q-6-1's probe-block move in Image3D.run():
  implement in approval order; if both land here, the later rebases onto
  the moved block.

## Constraints consulted

- TOB-2 (stable stdout, non-interactive) and the core spec "Loud failures"
  constraint; the sibling handlers' existing stderr pattern is the local
  convention.
