---
spec: omlx.spec.md
---

# Omlx — testing

## Automated Testing

| Test File | Type | What It Covers |
|-----------|------|----------------|
| `Tests/TobKitTests/OmlxTests.swift` — `OmlxTests.testFormatTokenCountAddsThousandsSeparators` | XCTest | `formatTokenCount`: `3885530` → `3,885,530`; zero and nil → `0` (REQ-omlx-9). |
| `Tests/TobKitTests/OmlxTests.swift` — `OmlxTests.testFormatGiBBytesToGiB` | XCTest | `formatGiB`: byte counts → two-decimal GiB; zero/nil → `0.00` (REQ-omlx-9). |
| `Tests/TobKitTests/OmlxTests.swift` — `OmlxTests.testTextBarFillsAndClamps` | XCTest | `textBar`: fill ratio, zero fill, clamp above 100%, zero maximum → all empty (REQ-omlx-2 Memory section, REQ-omlx-9). |
| `Tests/TobKitTests/OmlxTests.swift` — `OmlxTests.testFormatUptime` | XCTest | `formatUptime`: `3122.8` → `52m 03s`, `45` → `45s`, nil → `0s` (REQ-omlx-9). |
| `Tests/TobKitTests/OmlxTests.swift` — `OmlxTests.testFormatPercentReturnsPercentage` | XCTest | `formatPercent`: fraction → `96.15%`; zero/nil forms (REQ-omlx-9). |
| `Tests/TobKitTests/OmlxTests.swift` — `OmlxTests.testUsageRangeValidation` | XCTest | `isValidUsageRange`: all six ranges accepted, `bogus` rejected (REQ-omlx-4). |
| `Tests/TobKitTests/OmlxTests.swift` — `OmlxTests.testNormalizeUsageRangeDefaultsToToday` | XCTest | `normalizeUsageRange`: nil → `today`, `MONTH` → `month`, `bogus` → `today` (REQ-omlx-4). |
| `Tests/TobKitTests/OmlxTests.swift` — `OmlxTests.testByteCountParsesSizeStrings` | XCTest | `OmlxClient.byteCount`: `"200GB"` → 200 GiB in bytes, `NSNumber` passthrough, nil (REQ-omlx-7). |
| `Tests/TobKitTests/OmlxTests.swift` — `OmlxEndpointTests.testEndpointURLAppendsPathAndQuery` | XCTest | `endpointURL`: `/api/status` and `/admin/api/usage?range=7d` built correctly (REQ-omlx-1). |
| `Tests/TobKitTests/OmlxTests.swift` — `OmlxEndpointTests.testBaseURLDefaultsAndOverrides` | XCTest | `baseURL`: nil → `http://127.0.0.1:8000`, explicit override kept (REQ-omlx-1). |

Run with `swift test` (also run by CI, `.github/workflows/ci.yml`).

Gap (honest): the live paths — `fetchStatus`/`fetchModels`/`fetchUsage` against a real
server, Keychain key resolution (`resolveAPIKey`), `brew services list` parsing
(`serviceState`), and the full report rendering — have no automated tests. The HTTP layer
is not mocked in any suite.

## Manual Testing

- [ ] `tob omlx status` with the server running: all six sections render; Server shows version and uptime; Models table shows `●`/`○` markers and the three team models (REQ-omlx-1, REQ-omlx-2).
- [ ] `tob omlx status --json`: parses as JSON; top-level keys are exactly `server`, `models`, `usage`, `cache`, `service`; diff the pretty report against it for the same values (REQ-omlx-3).
- [ ] Secret check: run both forms and `rg -i "key"` over the output — no Keychain value, no `settings.json` content (REQ-omlx-5, REQ-omlx-7; TOB-4).
- [ ] `tob omlx status --range 7d` (and `yesterday`, `30d`, `90d`, `month`): the Usage section header and per-model totals change accordingly (REQ-omlx-4).
- [ ] `tob omlx status --range bogus`: identical to `--range today` (REQ-omlx-4).
- [ ] `OMLX_API_KEY=<key> tob omlx status`: works; the key appears nowhere in stdout/stderr (REQ-omlx-5).
- [ ] `tob omlx status --url 127.0.0.1:1`: exits 1, stdout says `oMLX is not reachable at http://127.0.0.1:1 (start it with: omlx start)` (REQ-omlx-6).
- [ ] `tob omlx status --url 127.0.0.1:8000 --json` with the server down: stderr `oMLX status failed: …`, exit 1 (REQ-omlx-6).
- [ ] SSD cache section: the used GiB matches `du -sh ~/.omlx/cache`; the max GiB matches the `ssd_cache_max_size` value in `~/.omlx/settings.json` (read only that value, per house rules) (REQ-omlx-7).
- [ ] Service state: with the brew service started, `--json` shows `service.running: true`; after `brew services stop omlx`, it shows `false` (REQ-omlx-8).

## Edge Cases & Boundary Conditions

| Scenario | Expected Behavior |
|----------|-------------------|
| Server down / port closed | Unreachable message + exit 1 (REQ-omlx-6); no stack trace. |
| HTTP 4xx/5xx from the server | `oMLX status failed: oMLX returned HTTP <code>: <body>` on stderr, exit 1. |
| API key absent from env and Keychain | Requests sent without Authorization header; command still succeeds if the server needs no auth. |
| `OMLX_API_KEY` set but empty | Treated as absent (code checks non-empty), falls back to Keychain. |
| `--url` without a scheme (`localhost:9999`) | `http://` prefixed; trailing slashes stripped. |
| `settings.json` missing or malformed | Cache max renders 0; the report still completes. |
| `ssd_cache_max_size` as `"200GB"` vs `214748364800` | Both yield 200 GiB (string suffix vs raw bytes). |
| Server omits optional fields (e.g. `default_model`) | Values render as `0`/`-`/empty; no crash (all DTO fields optional). |
| `brew` not on PATH | `serviceState` returns not-installed; `--json` still encodes a `service` object. |
