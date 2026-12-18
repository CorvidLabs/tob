---
change: retire-the-raw-hc-passthrough-tob-15-remove-tob-s-hc-subcommand-now-that-the-native-verbs-cover-the-seat-loop-the
artifact: requirements
---

# Requirements

Canonical requirements touched (deltas in `deltas/core.md`, applied on
approval):

- **REQ-core-11 (removed)** — the `tob hc` Herdr Core passthrough is retired
  (TOB-15): the subcommand leaves the registered tree, no argument is ever
  forwarded, an invocation that still names `hc` is refused with one plain
  stderr line naming `tob agent` / `tob task` / `tob harness run` and exit 1,
  and the `hc` binary dependency stays for HcClient consumers (HerdrHarness,
  AgentsLive, PartyDps, Dashboard), the herdr default backend and the step-7
  surfaces that remain on `hc` directly.
- **REQ-core-1 (modified)** — the "exactly" subcommand list drops `hc`; the
  stability AC is qualified for the retired verb. The list's pre-existing
  drift (`state` listed, `task`/`agents` omitted) is named in the delta text
  and reported, not silently rewritten.
- **REQ-core-9 (modified)** — `tob guide models` prints `tob harness run …`
  launch examples (roster-derived, template named) plus the retirement line;
  the ACs are unchanged and still hold.
- **REQ-core-14 (modified)** — the streaming-Shell AC's example moves from the
  retired `tob hc read --lines 200` to the surviving `tob agent <name> read
  --lines 200` over the same streaming Shell; the requirement itself is
  unchanged.

Reported, not reachable by delta: the Constraints section of
specs/core/requirements.md ("Passthrough commands (`tob hc`) propagate the
child's exit code") and specs/core/testing.md's stale checklist — both named
in the report for the human/orchestrator.
