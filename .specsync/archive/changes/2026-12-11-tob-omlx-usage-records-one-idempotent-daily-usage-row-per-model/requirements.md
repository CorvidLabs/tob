---
change: tob-omlx-usage-records-one-idempotent-daily-usage-row-per-model
artifact: requirements
---

# Requirements

REQ-omlx-10 (new, `specs/omlx/requirements.md`, full text in
`deltas/omlx.md`): `tob omlx usage` SHALL record the local oMLX usage report as
daily history — one JSON row per (day, model) in
`<tob data directory>/usage/daily.jsonl`, `$TOB_USAGE` overriding the directory the
way `$TOB_LEDGER` overrides the ledger's.

The row SHALL carry exactly `date`, `model`, `requests`, `completion_tokens`,
`prompt_tokens`, `total_tokens`, `generation_tps`, `generation_seconds` and
`cache_efficiency`; token counts as integers; a field the server omits recorded as 0
and never invented.

Recording SHALL be idempotent — the same day again updates that day's rows with the
newer numbers and leaves other days alone — and a line on file that is not a row
SHALL be counted and reported on stderr, never dropped in silence.

The command reads the same usage report through the same client, base URL resolution,
authentication and range normalization as `tob omlx status` (REQ-omlx-1, REQ-omlx-4),
SHALL never call an endpoint that returns a credential, and SHALL print no secret
(TOB-4). `--json` prints the rows written; an unreachable server prints the plain
not-reachable line, exits non-zero and writes no file (REQ-omlx-6, TOB-6).

No existing requirement changes: `tob omlx status`, its report sections and its
`--json` object keep their current text and behaviour.

Acceptance Criteria:
- A written row decodes to exactly the nine pinned keys.
- The same day recorded twice leaves one row per model with the later numbers; another day's row is untouched.
- Omitted timing fields record 0, never an invented number.
- An unreadable line on file is counted and reported, not silently dropped.
- The handler the CLI runs, driven twice through a stubbed transport, leaves one row per model and prints them under `--json`.
- The real command against an unreachable server exits non-zero and writes no file.
- `tob omlx usage` is registered on the `omlx` group; an unknown word under `omlx` is a usage error.
