---
change: harness-run-honors-the-tob-seats-seats-file-override-and-the-providers-file-resolves-from-home
artifact: design
---

# Design

One resolver, one override, one providers source.

- `SeatConfig.resolve(name:inHome:env:)` takes the seats-file override and
  hands it to `SeatsConfig.resolve`. The caller that owns the process
  environment supplies it, so the library stays free of `ProcessInfo` and the
  two command paths (`harness run`, `seat show`) pass `TOB_SEATS` the same way
  `AgentCommandHarness` already does.
- `SeatsConfig.resolve` calls `providers(inHome:env: nil)`. `providers()` reads
  its `env` argument as the providers *file path*, so handing it the seats
  override is what made a `TOB_SEATS`-pointed roster refuse every seat as
  unknown-provider. The config home is the one place the providers file comes
  from, and it already follows `TOB_CONFIG_HOME`.
- Rejected: `TOB_PROVIDERS` as a second override. It appeared in the first
  commit of this branch, no test or document referenced it, and it split one
  setting into two without a caller.
- `tob onboard` writes `provider` and `runtime` on every seat of the template.
  A seat without them is an incomplete seat and refuses, so a fresh roster has
  to be runnable out of the box rather than after a hand edit.

No new type, no new file, no persisted format changes. The seats file format is
untouched; only which file a resolver reads changes.