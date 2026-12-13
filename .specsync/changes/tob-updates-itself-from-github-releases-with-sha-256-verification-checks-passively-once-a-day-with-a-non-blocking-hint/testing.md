---
change: tob-updates-itself-from-github-releases-with-sha-256-verification-checks-passively-once-a-day-with-a-non-blocking-hint
artifact: testing
---

# Testing

# Testing

Planned pins (red first): fake release server — happy path installs after a
matching checksum; checksum mismatch refuses and leaves the old binary; offline
exits non-zero with a plain message; daily-stamp logic (fresh = no network call,
stale = one bounded call, newer = hint, current = silent); guide/onboard carry
the session-first rule. Full suite before handoff.
