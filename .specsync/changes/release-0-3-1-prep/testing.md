---
change: release-0-3-1-prep
artifact: testing
---

# Testing

## Planned verification

- `swift test` (full suite) — real counts after the run.
- Unscoped `specsync check` (no `--spec`) — must exit 0 once the duplicate ownership is
  removed; this is the check q-1 could not clear.
- Live: `swift build && .build/debug/tob image statsu` must fail with a usage error and
  queue nothing; `tob --version` → `0.3.1`; `tob env` → `TobKit v0.3.1`; then
  `tob image generate --backend comfyui --model sdxl-turbo --timeout 300 --out <tmp> -- "a red cube"`
  must still save a PNG (the explicit-subcommand path is unchanged).
- Grep for stale `0.3.0` version strings in the files this change declares.

## Results

_(appended as runs complete)_