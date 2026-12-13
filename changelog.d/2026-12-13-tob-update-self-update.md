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
