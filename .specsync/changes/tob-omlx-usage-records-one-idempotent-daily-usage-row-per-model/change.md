---
id: tob-omlx-usage-records-one-idempotent-daily-usage-row-per-model
state: verifying
type: feature
base_commit: f378425e16e74dbf754866de1fb2cb23d8db2d32
---

# Tob omlx usage records one idempotent daily usage row per model

## Intent

tob omlx usage records one idempotent daily usage row per model

## Affected Canonical Specs

- `omlx`

## Acceptance Criteria

- tob omlx usage fetches the same oMLX usage report tob omlx status fetches and records one JSON row per (day, model) in the tob usage history file daily.jsonl under the user data directory; running it twice on the same day leaves exactly one row per model holding the later values, with every other day's rows untouched; --json prints the rows it wrote; an unreachable server exits non-zero with a plain message and writes no file; and no API key or secret reaches the file, stdout or stderr.

## No-spec Rationale

Not applicable
