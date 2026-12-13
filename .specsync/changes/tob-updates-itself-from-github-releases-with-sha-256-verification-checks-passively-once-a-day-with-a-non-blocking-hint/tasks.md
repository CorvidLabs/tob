---
change: tob-updates-itself-from-github-releases-with-sha-256-verification-checks-passively-once-a-day-with-a-non-blocking-hint
artifact: tasks
---

# Tasks

- [x] Chough session 2026-12-13-tob19-cli-selfupdate bound to TOB-19
- [x] SpecSync change created; interview answered; delta REQ-core-cli-update-1 drafted
- [x] Red-first pins (worker) — 17 pins in Tests/TobKitTests/SelfUpdateTests.swift (localhost fake release server, RawHTTPTests fixture pattern). Red evidence: `swift build --build-tests` exit 1 before implementation (SelfUpdate/SelfUpdateConfig/UpdateCommand not in scope); after the pins compiled against the implementation, `swift test --filter SelfUpdateTests` 17/17.
- [x] Implementation (worker) — Sources/TobKit/SelfUpdate.swift (URLSession GitHub API fetch, CryptoKit SHA-256 verify, tar extract, atomic stage+rename install mirroring scripts/install.sh, platform guard, daily stamp, passive check); Sources/tob/Commands/Update.swift (`tob update` + UpdateHintSurface); Tob.swift (update on the registered surface, bare `--version` interception with the hint on stderr, status hint); Onboard.swift (workflowTeaching session-first lines); guide chough session-first section. Explicit network only; no silent retries; oMLX never touched.
- [x] Full suite + lint + evidence (worker) — `swift test` 833 executed, 0 failures, 1 skipped, exit 0; `python3 tools/lint_limits.py` exit 0 (clean); real-path smoke: `.build/debug/tob --version` → 0.6.0 exit 0 with the stamp written (~/.config/tob/update-stamp.json {"day":"2026-12-13","latest":"0.6.0"}), `tob guide chough` carries the session-first rule, `TOB_UPDATE_API_BASE=http://127.0.0.1:1 tob update` → "tob update: network failure: cannot reach 127.0.0.1…" exit 1, nothing installed.
