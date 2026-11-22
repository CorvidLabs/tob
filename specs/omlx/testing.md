---
spec: omlx.spec.md
---

# Omlx — testing

## Automated tests

The real automated tests that exist today for the omlx module:

- `Tests/TobKitTests/OmlxTests.swift` — `OmlxTests` (run with `swift test`, also in CI `.github/workflows/ci.yml`):
  - `testFormatTokenCountAddsThousandsSeparators` — token counts with thousands separators (REQ-omlx-9).
  - `testFormatGiBBytesToGiB` — byte counts as two-decimal GiB (REQ-omlx-9).
  - `testTextBarFillsAndClamps` — `█`/`░` text bar, clamp, zero maximum (REQ-omlx-2 Memory section, REQ-omlx-9).
  - `testFormatUptime` — uptime formatting (`52m 03s`, `45s`) (REQ-omlx-9).
  - `testFormatPercentReturnsPercentage` — cache efficiency as a percentage string (REQ-omlx-9).
  - `testUsageRangeValidation` — all six valid ranges accepted, `bogus` rejected (REQ-omlx-4).
  - `testNormalizeUsageRangeDefaultsToToday` — nil → `today`, `MONTH` → `month`, `bogus` → `today` (REQ-omlx-4).
  - `testByteCountParsesSizeStrings` — `"200GB"` → 200 GiB bytes; numeric passthrough; nil (REQ-omlx-7).
- `Tests/TobKitTests/OmlxTests.swift` — `OmlxEndpointTests`:
  - `testEndpointURLAppendsPathAndQuery` — `/api/status`, `/admin/api/usage?range=7d` built correctly (REQ-omlx-1).
  - `testBaseURLDefaultsAndOverrides` — nil → `http://127.0.0.1:8000`; explicit override kept; bare `host:port` normalised (REQ-omlx-1).

Automated coverage of the module's REQ ids (`REQ-omlx-1` … `REQ-omlx-9`):

- REQ-omlx-1 — covered by `OmlxEndpointTests` tests (URL building / base URL normalisation).
- REQ-omlx-2 — covered by `testTextBarFillsAndClamps` (Memory bar); full report section rendering not covered.
- REQ-omlx-3 — **not covered** (the `--json` report decoding/shape has no automated test).
- REQ-omlx-4 — covered by `OmlxTests` range validation/normalisation tests.
- REQ-omlx-5 — **not covered** (API-key resolution / Bearer header / never-print has no automated test).
- REQ-omlx-6 — **not covered** (failure handling / unreachable / HTTP error paths have no automated test).
- REQ-omlx-7 — covered by `testByteCountParsesSizeStrings` (cache cap parsing).
- REQ-omlx-8 — **not covered** (brew service state read has no automated test).
- REQ-omlx-9 — covered by the `OmlxTests` formatting tests.

## Manual QA

Short concrete flows, tied to the REQ ids:

- [ ] `swift run tob omlx status` with the server running → all sections render; `── Server ──` … `── SSD cache ──` headers exact (REQ-omlx-1, REQ-omlx-2).
- [ ] `swift run tob omlx status --json` → parses as JSON; top-level keys exactly `server`, `models`, `usage`, `cache`, `service` (REQ-omlx-3).
- [ ] Secret check: run both forms and grep the output — no Keychain value, no `settings.json` content (REQ-omlx-5, REQ-omlx-7).
- [ ] `swift run tob omlx status --range 7d` → `── Usage (7d) ──`; `--range bogus` → same as `today` (REQ-omlx-4).
- [ ] `OMLX_API_KEY=<key> swift run tob omlx status` → key appears nowhere in stdout/stderr (REQ-omlx-5).
- [ ] `swift run tob omlx status --url 127.0.0.1:1` → exit 1, unreachable message (REQ-omlx-6).
- [ ] SSD cache section: used GiB matches `du -sh ~/.omlx/cache`; cap matches the `ssd_cache_max_size` value (REQ-omlx-7).
- [ ] Service state: `--json` shows `service.running` true/false around `brew services start/stop omlx` (REQ-omlx-8).

## Gaps

REQ ids with no automated or manual QA coverage yet:

- REQ-omlx-3 — no automated test (JSON report shape) and no manual QA flow executed in this session for the full report.
- REQ-omlx-5 — no automated test for key resolution/Bearer/never-print, and no manual QA flow executed for the `OMLX_API_KEY` path.
- REQ-omlx-6 — no automated test for failure handling; the manual flows above are checklist items not yet executed in this session.
- REQ-omlx-8 — no automated test for the brew service read; no manual QA flow executed for the running/not-running transitions.
