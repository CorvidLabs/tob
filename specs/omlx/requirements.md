---
spec: omlx.spec.md
---

# Omlx — requirements

`Sources/TobKit/Omlx.swift` — the client for the local oMLX model server. The only command
today is `tob omlx status` (command struct in `Sources/tob/Tob.swift`, all logic in
`OmlxClient` + the formatting helpers). The dashboard and the `/omlx` Pi overlay reuse
`OmlxClient` under their own contracts.

## Requirements

### REQ-omlx-1 — `tob omlx status` reads the local server

`tob omlx status` SHALL query the local oMLX server and print a human-readable report.
The base URL defaults to `http://127.0.0.1:8000` and is overridable with `-u/--url`
(a bare `host:port` gets `http://` prefixed; trailing slashes are stripped). It performs
three authenticated GETs: `/api/status`, `/v1/models/status`, and
`/admin/api/usage?range=<range>`, then reads the SSD cache and service state locally.

Acceptance criteria:
- All three endpoints are hit before any output; the report is headed
  `🖥️  tob omlx status — <baseURL>` and ends `🏁 tob omlx status complete`.
- `--url localhost:9999` is accepted and normalised to `http://localhost:9999`.
- Satisfies TOB-5 (only the local server is contacted).

### REQ-omlx-2 — Report sections

The text report SHALL contain these sections, in order:

1. **Server** — status, version, human uptime (`52m 03s` style),
   `N loaded / N discovered / N loading` models, the default model when set, and custom
   kernel names when present.
2. **Memory** — `model memory: <used> GiB / <max> GiB`, a 30-cell `█`/`░` text bar, and
   the used percentage.
3. **Models** — an aligned table, one row per model from `/v1/models/status`:
   `●` (loaded) or `○` marker, id, size in GiB (`actualSize`, falling back to
   `estimatedSize`), context length, reasoning efforts (`reasoningEfforts`, falling back
   to `reasoningLevels`), and `pinned: yes/no`.
4. **Usage (<range>)** — requests, prompt/completion/cached/total tokens
   (thousands-separated), cache efficiency, prefill and generation tok/s, and a
   per-model list (`<id>  requests: N  total tokens: N`).
5. **Live** — active and waiting requests.
6. **SSD cache** — the cache directory (`~/.omlx/cache`), used GiB, and the configured
   max GiB.

Acceptance criteria:
- Each missing/nondisclosable value renders as `0`, `-`, or an empty line — never a
  crash or `nil` literal.
- Section headers are exactly `── Server ──`, `── Memory ──`, `── Models ──`,
  `── Usage (<range>) ──`, `── Live ──`, `── SSD cache ──`. Satisfies TOB-1.

### REQ-omlx-3 — `--json` output

`tob omlx status --json` SHALL print one combined JSON object — pretty-printed with
sorted keys — with exactly the fields `server`, `models`, `usage`, `cache`, and
`service`, decoded from the same three endpoints plus the local cache/service reads.
It SHALL contain no secrets. Satisfies TOB-2 (stable, machine-readable output) and TOB-4.

Acceptance criteria:
- The output parses as JSON and matches the `OmlxStatusReport` shape.
- No API key or Keychain value appears anywhere in the output (the key is only ever used
  in the `Authorization` request header).

### REQ-omlx-4 — Usage ranges

The usage range SHALL default to `today`. Valid values are `today`, `yesterday`, `7d`,
`30d`, `90d`, `month` (case-insensitive, trimmed); any other value SHALL be silently
normalised to `today`.

Acceptance criteria:
- `tob omlx status --range 7d` queries `/admin/api/usage?range=7d` and prints
  `── Usage (7d) ──`.
- `--range bogus` behaves exactly like `--range today`.
- Unit tests in `Tests/TobKitTests/OmlxTests.swift` pin `isValidUsageRange` and
  `normalizeUsageRange` (incl. `MONTH` → `month`, `bogus` → `today`). Satisfies TOB-9.

### REQ-omlx-5 — Authentication

The oMLX API key SHALL be resolved in this order: the `OMLX_API_KEY` environment
variable (when non-empty), else the macOS Keychain item `omlx`
(`security find-generic-password -s omlx -w`). When a key is present it SHALL be sent as
`Authorization: Bearer <key>` on every request. The key SHALL never be printed — not in
the text report, not in the `--json` object, not in any error message. Satisfies TOB-4.

Acceptance criteria:
- With `OMLX_API_KEY` set, requests carry the Bearer header (observable in the oMLX
  server log); the value appears nowhere in `tob`'s stdout/stderr.
- When no key is resolvable, requests go out unauthenticated and the command still works
  against a server that does not require auth.
- A Keychain read failure is non-fatal (treated as no key).

### REQ-omlx-6 — Failure handling

When the server is unreachable (connection failure), `tob omlx status` SHALL print
`oMLX is not reachable at <url> (start it with: omlx start)` and exit 1. Any other fetch
or decode failure SHALL write `oMLX status failed: <error>` to stderr and exit 1. A
non-2xx HTTP response SHALL surface as `oMLX returned HTTP <code>: <body>` through the
same path. Satisfies TOB-6.

Acceptance criteria:
- `tob omlx status --url 127.0.0.1:1` (nothing listening) exits 1 with the unreachable
  message on stdout.
- The exit code is non-zero in every failure path; nothing fails silently.

### REQ-omlx-7 — SSD cache section

The SSD cache read SHALL sum the on-disk size of `~/.omlx/cache` (missing directory = 0)
and read the configured cap from `~/.omlx/settings.json` under
`cache.ssd_cache_max_size`. The value SHALL be accepted either as a number of bytes or as
a string with a binary unit suffix (`B/K(KI)B/M(MI)B/G(GI)B/T(TI)B`, case-insensitive).
`cache.ssd_cache_max` is accepted as a fallback alias, but only in numeric form (the code
casts that path to `NSNumber`). `tob` SHALL parse only that one value — it never reads or
prints the rest of `settings.json` (which holds the API keys).

Acceptance criteria:
- `cache.ssd_cache_max_size: "200GB"` yields a 200 GiB cap; a numeric value is used as
  bytes; a missing file or key yields max 0.
- The string-suffix form is honoured only for the primary `ssd_cache_max_size` key;
  `ssd_cache_max` works only when numeric (code reads that path as `NSNumber`).
- Unit tests pin the parser (`testByteCountParsesSizeStrings`) and the bar/percent
  formatters in `Tests/TobKitTests/OmlxTests.swift`. Satisfies TOB-4.

### REQ-omlx-8 — Service state

The service state SHALL be read from `brew services list`: the `omlx` row, when present,
is reported as installed, with `running` true only when its state is `started`. A missing
`brew`, a non-zero exit, or no `omlx` row yields `{name: "omlx", installed: false,
running: false}`. Service state appears only in the `--json` report, not the text report.

Acceptance criteria:
- With the oMLX brew service started, `--json` shows `service.running == true`.
- The text report has no service section.

### REQ-omlx-9 — Formatting helpers

The public formatting helpers SHALL format: token counts with thousands separators
(`3885530` → `3,885,530`); byte counts as GiB with two decimals; uptimes
(`3122.8` → `52m 03s`, `45` → `45s`, hours shown only when ≥ 1h); a `█`/`░` text bar that
clamps to 0…width (zero maximum → all empty); cache efficiency as a percentage string;
and tok/s with two decimals. Nil/negative inputs render as the documented zero forms.

Acceptance criteria:
- All behaviour is pinned by unit tests in `Tests/TobKitTests/OmlxTests.swift`
  (`testFormatTokenCountAddsThousandsSeparators`, `testFormatGiBBytesToGiB`,
  `testTextBarFillsAndClamps`, `testFormatUptime`, `testFormatPercentReturnsPercentage`).
  Satisfies TOB-9.

## Constraints

- **Local only (TOB-5).** The only network peer is the oMLX server (default
  `127.0.0.1:8000`); local reads are limited to `~/.omlx/cache`,
  `~/.omlx/settings.json` (one value), the Keychain, and `brew services list`.
- **Never print a secret (TOB-4).** The API key and Keychain contents never reach
  stdout, stderr, logs, or the JSON report; `settings.json` is read for exactly one
  numeric field.
- **Loud failures (TOB-6).** Every failure path exits non-zero with a plain, actionable
  message (REQ-omlx-6).
- **Optional fields.** All DTO fields are optional; the client tolerates the server
  omitting fields (renders zero/`-` forms) rather than failing.

## Out of Scope

- The `/omlx` live overlay in Pi — pi module (`pi-extensions/omlx-status.ts`), which
  consumes `tob omlx status --json`.
- The dashboard's oMLX cards — dashboard module, which reuses `OmlxClient`.
- Starting/stopping or configuring the oMLX server; model loading and unloading;
  anything that writes to the server (all endpoints used here are GET).
- `tob omlx` subcommands other than `status` (none exist today).

### REQ-omlx-10

`tob omlx usage` SHALL record the local oMLX usage report as daily history. It SHALL
read the usage report through the same client, the same base URL resolution (`--url`,
then `$TOB_OMLX_URL`, else the local default), the same authentication and the same
range normalization `tob omlx status` uses (REQ-omlx-1, REQ-omlx-4), from the same
endpoint that command already reads. It SHALL NOT read any admin endpoint that
returns a credential — `/admin/api/stats` in particular — and SHALL print no key or
token anywhere (TOB-4).

The report SHALL be written to the usage history file
`<tob data directory>/usage/daily.jsonl`, one JSON object per line, one row per
(day, model). `$TOB_USAGE` SHALL override the data directory the same way
`$TOB_LEDGER` overrides the ledger's. Each row SHALL carry exactly these keys and no
others: `date` (the local calendar day `yyyy-MM-dd` the snapshot ran on), `model`,
`requests`, `completion_tokens`, `prompt_tokens`, `total_tokens`,
`generation_tps`, `generation_seconds`, `cache_efficiency`. Token counts SHALL be
recorded as integers; a field the server omits SHALL be recorded as 0 and never
invented by tob.

Recording SHALL be idempotent: recording the same day again SHALL update that day's
rows with the newer numbers instead of appending a second copy, and SHALL leave every
other day's rows exactly as they were. A line in the file that is not a row SHALL be
counted and reported on stderr, never dropped in silence and never rewritten away by
the merge.

`--json` SHALL print the rows just recorded as one JSON object. Without it the command
SHALL print the plain per-model summary and the file it wrote. An unreachable server
SHALL print the same plain not-reachable line `tob omlx status` prints, exit non-zero
and write no file (REQ-omlx-6, TOB-6).

Acceptance Criteria:
- A row the command writes decodes to exactly the nine pinned keys, snake_case.
- Recording the same day twice leaves one row per model holding the later numbers, and a row from an earlier day is untouched.
- A model whose payload omits the timing fields records 0 for them.
- A line on file that is not a row is counted and reported, not silently dropped.
- The handler the CLI runs, driven twice through a stubbed transport, leaves one row per model in the file and prints them under `--json`.
- The real command, really parsed and run, against an unreachable server exits non-zero and writes no file.
- `tob omlx usage` is registered on the `omlx` group, and an unknown word under `omlx` is a usage error.

### REQ-omlx-11

`tools/bench_cli.py`, `tools/bench_models.py` and `tools/bench_tok.py` SHALL
benchmark models against the oMLX server's OpenAI-compatible API
(`http://127.0.0.1:8000/v1` by default) instead of Ollama. The model list SHALL
come from `GET /v1/models`; generation SHALL use `POST /v1/chat/completions`
(streaming, `stream_options: {include_usage: true}`); token counts SHALL be read
from the response's `usage.prompt_tokens` / `usage.completion_tokens`; tok/s
SHALL be `completion_tokens` divided by the actual elapsed generation time.
Reasoning content (`delta.reasoning_content`) SHALL not be captured as answer
text. Each tool SHALL accept `--base-url <url>` and `--api-key-env <name>`;
when the env var is unset or empty, requests go out unauthenticated. The API key
SHALL never be printed. The fledge lanes `bench-models`, `bench-models-full` and
`bench` SHALL run these tools against the live server and produce numbers.

Acceptance Criteria:
- `python3 tools/bench_tok.py <model>` against the live server prints a line with real token counts and tok/s (not an error).
- `--base-url` and `--api-key-env` override the defaults; with the env var unset no `Authorization` header is sent.
- No Ollama endpoint (`localhost:11434`, `/api/generate`, `/api/chat`) or the `ollama` CLI remains in the three tools.
- `tools/tests/test_bench_omlx.py` fails before the change and passes after; `swift test` stays green.

