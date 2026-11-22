---
change: fix-q1
artifact: testing
---

# Testing

## Planned verification

- `swift test` (full suite), real counts recorded below after the run.
- Unscoped `specsync check` (no `--spec`) — expected to surface the cross-spec
  ownership issue (Tob.swift/TobKit.swift owned by `core` and `image`), which is
  side-quest q-5 and Leif's call; the result is recorded verbatim, not fixed here.
- Mutation checks with `swift test --filter ComfyUITests`: `KSampler.model` →
  `["1",1]` and `VAEDecode.samples` → `["3",0]` must each fail; then reverted.
- Live acceptance (q-1-5), run after the tests pass, with the ComfyUI queue confirmed
  empty (`curl -s http://127.0.0.1:8188/queue`) — never cancelling a job we did not
  queue; one model at a time with the freshly built `.build/debug/tob`:

  ```
  .build/debug/tob image generate --backend comfyui --model sdxl-turbo --timeout 300 --out <tmpdir> -- "a red cube"
  .build/debug/tob image generate --backend comfyui --model sd15      --timeout 300 --out <tmpdir> -- "a red cube"
  .build/debug/tob image generate --backend comfyui --model sdxl      --timeout 300 --out <tmpdir> -- "a red cube"
  ```

  Each run must print `[tob image] saved:`, exit 0, and `file <path>` must report a PNG.
  The real commands and output are appended below.

## Results

_(appended as runs complete)_