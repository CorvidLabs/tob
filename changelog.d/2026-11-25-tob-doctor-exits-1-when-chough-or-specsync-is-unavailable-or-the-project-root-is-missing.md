# Changelog — tob doctor fails loudly on a missing root or unavailable binary

- **Fixed**: `tob doctor -r <path>` with a missing project root now exits 1
  with one plain line naming the root (`tob doctor: no such project root at
  <path>` on stderr) before any child process is launched, instead of
  annotating the failure and exiting 0 (quest q-6-2, REQ-core-5).
- **Fixed**: when the `chough` or `specsync` binary cannot be launched, the
  existing `(chough unavailable: …)` / `(specsync unavailable: …)` annotation
  is kept, a `✗` failure line is now recorded per missing binary, and the
  command exits 1 without printing `═══ doctor complete ═══` (pre-fix: exit
  0).
- Success path unchanged: an existing root with both children exiting 0
  still prints the combined report, `═══ doctor complete ═══`, and exits 0.
  Pinned by three real-path `TobCommandTests` (missing root, unavailable
  binaries via injected executables, success with fake zero-exit children).
