---
change: provider-registry-slice-1-providers-toml-read-validate-resolve-by-profile-name-tob-providers-list-and-test-with-the
artifact: tasks
---

# Tasks

- [x] ProviderRegistry.swift (parse, validate, resolve, injectable key resolver).
- [x] Probe engine (5s timeout, redirect refusal, omlx-only pre-probe, ok predicate).
- [x] `tob providers list` + `test` verbs wired.
- [x] URLProtocol-fake tests (23 cases, 0 failures) + live omlx check (green) + dead-port no-hang check (fails fast).
- [x] lint exit 0 (no breaches); swift test 507/0 twice; rune leg 8 PASS lines; herdr leg 7/7; ship and PR follow the review.
