# Changelog — tob updates itself: `tob update` with SHA-256 verification, a passive daily hint, and the chough-first rule in the binary

- **Added**: `tob update` (TOB-19, REQ-core-cli-update-1) — the self-update
  path the CLI carries on a stranger's machine: fetch the latest GitHub
  release, download the release asset for the running platform, verify its
  SHA-256 against the published checksum, and replace the binary only after
  verification succeeds — the `scripts/install.sh` logic (stage beside the
  destination, chmod 755, rename over) in the binary. Network use is explicit
  only: offline or unreachable GitHub exits non-zero with a plain message
  naming the failure, nothing retries silently, and oMLX is never touched.
  The platform guard mirrors install.sh: release assets are Apple Silicon
  macOS only; every other platform is told to build from source.
- **Added**: the passive daily release hint. `tob --version` and `tob status`
  read a cached daily stamp (`update-stamp.json` in the tob config directory):
  a fresh stamp means no network call at all, an absent or stale stamp means
  exactly one bounded call (5s), and a non-blocking hint rides stderr —
  `ℹ️ tob X is available — run `tob update`` — only when a confirmed newer
  release exists. Current, offline, or a fresh stamp: silent. The hint never
  self-installs; the update is always explicit.
- **Added**: the chough-first workflow now ships in the binary. `tob guide
  chough` and `tob onboard` teach the session-first intent rule: open or
  resume the chough session before any `hi` capture (`chough session new
  <slug> --objective "…"`; `chough init --objective "…" --intent-scope <family>`
  for a fresh repo), run the captures inside the session, bind them with
  `chough checkpoint --criterion <id>`, then `chough next` before the first
  edit — so a machine that only installed the CLI learns the cycle from it.
- **Hardened** (review round 1): the installed member must be a regular file,
  not a symlink or directory, and must carry a Mach-O magic number before the
  rename — a mis-packaged asset can no longer brick the install; the outgoing
  binary is kept as `tob.prev` beside the install, so a bad release is
  survivable. Assets download from the tag-pinned channel
  (`releases/download/<tag>/…`), so the reported version names the bytes
  actually installed. An update must be strictly newer — a retracted or
  rolled-back release refuses with a plain message naming both versions;
  `--force` is the one way past the guard (an intentional downgrade). The
  `TOB_UPDATE_API_BASE` test seam is loopback-only and announces itself on
  stderr when active. Pre-release suffixes compare as older than the bare
  version (semver), so the hint never pushes an rc you already have. The tar
  extraction is bounded (120s). A thin Mach-O must also carry the arm64 CPU
type (fat binaries pass on their magic — they carry every architecture); a
  failed staging copy or mode fix is a plain named refusal, never a raw
  escaping error; and a malformed `TOB_UPDATE_API_BASE` surfaces as a one-line
  stderr note instead of silently disabling the daily hint.
