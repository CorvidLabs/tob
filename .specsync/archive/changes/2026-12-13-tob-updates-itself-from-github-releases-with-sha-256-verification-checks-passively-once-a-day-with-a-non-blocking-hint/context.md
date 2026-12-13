---
change: tob-updates-itself-from-github-releases-with-sha-256-verification-checks-passively-once-a-day-with-a-non-blocking-hint
artifact: context
---

# Context

# Context

q-19 completes criterion TOB-19 (Leif, 2026-12-11): tob ships as the CLI alone on a
stranger's machine; it needs an update path and version awareness. The repo already
has scripts/install.sh (the install logic tob update should mirror), the version
single-constant pin (TobKit.version, core.version-constant cases), and the raw
HTTP transport from the latency arc (Sources/TobKit/RawHTTP.swift — plain-http
GET; GitHub API is https, so URLSession stays for it). The prior capture was
orphaned by the checkout-reset bug family (2026-12-12-silent-push-failure) and
re-added under the permanent ID. Constraints: explicit network only, plain
failures, never touch oMLX, secrets never printed.
