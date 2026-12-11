---
change: tob-omlx-usage-records-one-idempotent-daily-usage-row-per-model
artifact: design
---

# Design

No visuals and no new interaction model: this is a CLI subcommand that writes a file,
so there is no prototype. What is decided here is the shape of the record and the
seams.

## The row

One JSON object per line, keys exactly:

```json
{"cache_efficiency":0.25,"completion_tokens":600,"date":"2026-12-11","generation_seconds":14.0,"generation_tps":42.8,"model":"glm-5.3-flash","prompt_tokens":2000,"requests":12,"total_tokens":2600}
```

`date` is the local calendar day the snapshot ran (`yyyy-MM-dd`); `model` is the
oMLX model id. Counts are integers; rates are numbers. Nothing else rides along — no
server metadata, no key, no path.

## The file and the merge

`<tob data>/usage/daily.jsonl`, `$TOB_USAGE` overriding the directory. The merge key
is `(date, model)`: an existing key keeps its position and takes the new numbers, a
new key is appended, and every other row is rewritten byte-for-byte as it was read.
That is what makes a second run on the same day an update rather than a duplicate.

## The seams

- `OmlxClient(baseURL:apiKey:session:)` — the injected transport, defaulting to the
  session it builds today. Same shape as `ComfyUIClient`.
- `OmlxUsageSnapshot.record(url:range:json:session:fileURL:)` — the handler body.
  `run()` calls it with nils and gets the live transport and the real file; the tests
  call it with a URLProtocol-faked session and a temp file. The command's real parse
  and real `run()` are pinned separately against an unreachable server, so the seam
  is never the only thing under test.
