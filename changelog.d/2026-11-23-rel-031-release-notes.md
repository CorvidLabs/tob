# Changelog — release 0.3.1 prep: spec ownership dedupe, `tob image` hardening, version alignment

- **`tob image` no longer has a default subcommand** (Leif, 2026-11-23): an unknown word
  after `tob image` (e.g. `tob image statsu`) is now a usage error — it can never start a
  generation with a typo as its prompt. Always name the subcommand: `tob image generate …`.
- **Spec ownership deduped (q-5)**: `Sources/TobKit/TobKit.swift` and `Sources/tob/Tob.swift`
  are owned by `specs/core` only; the unscoped `specsync check` passes again.
- **Versions aligned at 0.3.1**: the CLI and the TobKit library version (the latter was
  stuck at 0.2.0, so `tob env` reported a two-release-old library version).
- Carries the q-1 fix: the ComfyUI text-to-image graph matches the live server
  (`model_path`, `batch_size`), HTTP 400s print per-node errors, wait errors are
  distinguished, and `tob image status` decodes the real version key with a 5 s probe
  timeout and a strict `--server`.