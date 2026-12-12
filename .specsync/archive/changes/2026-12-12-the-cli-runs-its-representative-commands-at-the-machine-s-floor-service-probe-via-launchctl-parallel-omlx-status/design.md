---
change: the-cli-runs-its-representative-commands-at-the-machine-s-floor-service-probe-via-launchctl-parallel-omlx-status
artifact: design
---

# Design

No new design: the implemented architecture is being captured. Summary of the
committed shape (f7efb459..15f6a5ef):

- `Sources/TobKit/RawHTTP.swift` (new, 303 lines): minimal HTTP/1.1 GET over a
  POSIX socket for plain-http endpoints — content-length and chunked framing,
  split-write/EINTR-safe reads, honest throws (no fatalError), 401 and header/query
  passthrough. ByteBuffer helper. HTTPS unaffected (URLSession).
- `Sources/TobKit/Omlx.swift`: `async let` concurrency across the status gathers;
  lazy memoized API key inside the OmlxClient actor; single URLSession with a
  minimal configuration (no cache/cookies); transport selection — raw socket for
  plain http, URLSession otherwise; batched cache-directory property prefetch
  instead of per-child `fileExists`.
- `Sources/tob/Commands/Omlx.swift`: service probe via `launchctl print
  gui/<uid>/sh.brew.omlx` with `homebrew.mxcl.omlx` fallback; `brew services list`
  retained only on non-Darwin.
- `Tests/TobKitTests/RawHTTPTests.swift` (new, 229 lines): 11 tests over framing,
  failures, and passthrough behavior of the raw transport.

Design constraints honored: byte-identical behavior (same JSON keys/fields, pretty
output, exit codes, error messages); no benchmark special-casing; secrets never
printed; dep-pin rule untouched.