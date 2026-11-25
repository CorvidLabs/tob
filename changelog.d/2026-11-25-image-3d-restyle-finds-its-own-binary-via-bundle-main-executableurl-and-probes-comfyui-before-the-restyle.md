# Changelog — image 3d --restyle: probe ComfyUI first, find its own binary

- **Fixed**: `tob image 3d <img> --restyle "<desc>"` now probes the ComfyUI
  server (`GET /system_stats`) before starting the restyle render. With
  ComfyUI down, the command exits 1 with the isn't-running line immediately
  instead of after the minutes-long restyle `image generate` subprocess
  (quest q-6-1, REQ-core-30 — renumbered from REQ-core-28 at review round 4: _tob main's vault-read holds 28).
- **Fixed**: the restyle subprocess now runs this binary's own executable as
  resolved by `Bundle.main.executableURL` instead of the raw
  `CommandLine.arguments[0]` invocation string, which may be relative or a
  symlink.
- Runs without `--restyle` and the live-server flow are unchanged; pinned by
  `Image3DTests` (real-path command test on a dead server port).
