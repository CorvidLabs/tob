# Testing

- Full suite: 697 tests, 1 skipped, 0 failures; lint clean.
- Pins: cap parse (set/empty/absent/garbage), refusal wording (cap, count,
  holders), headroom incl. no-cap nil, per-source degradation in the report,
  real-path gather with a missing socket AND a missing hc binary,
  registered-surface pin, real tob.toml shape reader.

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-core-62 | AgentsLiveTests 7 tests (cap parse, refusal, headroom, report, gather degradation, surface pin, real-config reader) all pass; live run on this Mac lists 61 herdr terminals and names the cap line; full suite 697/1/0; lint clean. |
