---
change: migrate-the-tob-hc-residue-in-house-tooling
artifact: context
---

# Context

Follow-through on TOB-15 (q-14-3), whose scope Leif approved on 2026-12-17 in
the pi chat structured interview (relayed by the orchestrator): "Approve +
include residue; migrate both (live-suite.sh lines to tob agents --json,
retire the fledge.toml [tasks.hc] lane)". The q-14-1 inventory step 8 deferred
these two live citations to a separate task; this change is that task.

The retirement itself shipped at the head of this branch (`feat/tob-retire-hc-passthrough`):
`struct Hc` is gone from `Sources/tob/Commands/Harness.swift`, `tob hc <anything>`
is refused with one plain line, and the native verbs (`tob agent`, `tob task`,
`tob harness run`, `tob agents`) cover the seat loop. But two house-tooling
citations of the retired passthrough were left behind:

- `scripts/live-suite.sh` (lines 148 and 238) counted the run's tagged
  herdr sessions through `tob hc -- ls --json | jq ...` — that call now exits
  1 with the refusal line, so the herdr leg of the live suite is broken.
- `fledge.toml` carries a `[tasks.hc]` lane (`cmd = "~/.local/bin/tob hc $@"`)
  that wraps the retired passthrough.

The replacement for the count is `tob agents --json` (native since q-14-2,
REQ-core-63/64): one sorted-key object with an `agents` array of live sessions
(`address`, `finished`, `name`, `source`, `state`); finished terminals only
with `--all`. The herdr leg's before/after count keeps the same semantics —
count of live sessions whose name starts with the run's session-tag prefix.
