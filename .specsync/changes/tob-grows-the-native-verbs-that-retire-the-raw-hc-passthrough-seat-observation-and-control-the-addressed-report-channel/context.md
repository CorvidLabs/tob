---
change: tob-grows-the-native-verbs-that-retire-the-raw-hc-passthrough-seat-observation-and-control-the-addressed-report-channel
artifact: context
---

# Context

Leif, 2026-12-11: "tob should be a way for me or an orchestrator to talk to
agents on our machines and I'd like it to use the herdr core. So I think
tob should basically have a set of verbs and functionality to do those
things." TOB-15 (hi/tob.md) is the pinned criterion: tob talks to agents
through its own verbs — the raw herdr passthrough removed entirely, never a
fallback.

The 2026-12-16 inventory (/tmp/q14-inventory/INVENTORY.md, q-14-1) found tob
is 74% herdr already (AgentCommandHarness, 2615 lines, the full hc arg shape;
RuneHarness; 23 `hc`-shelled sites) but had no verbs for the conductor's
every-cycle work: seat read/wait/interrupt/rm (one-off runs), `task` (the
cargo/test/CI one-offs — the largest missing piece), the addressed report
channel (an agent's only reply leg today is `tob harness run`, which risks
duplicating the seat's session), `agents --json`, and the XP hooks. The
inventory sized steps 1-4 at ~5-6h; Leif decided the shape 2026-12-16:
`hc attach` stays human-only, trust dialogs/keys stay on `hc`, harness-run
pays XP, the family name is `task`, put/label/events/keep deferred.

Constraints already in the code that this change must honor: REQ-core-56
(one writer per checkout, the GitWriterGuard), REQ-core-62 (the `[agents]
max_live` cap, fail closed), REQ-core-41 + TOB-10 (XP pays for writes, never
reads, no daily cap), TOB-6 (plain refusals, not stack traces).

Prior attempt: commit 5202e95 (branch feat/tob-native-verbs) implemented
steps 1-3 + 4 as one diff. The 2026-12-16 review (REVIEW-q142.md, kept with
the session record) found 8 findings; this change carries the fixes as part
of the same declared scope, before any approval: F1 the background task's
writer hold was released at spawn (the doc's parity claim was false) — the
hold is now session-scoped; F2 these records (this change + delta + cases);
F3 `task rm` pays; F4 the idle session-level settle maps to `.done`; F5 hc
`not_found` refuses plainly; F6 trailing newlines; F7 `agents --json` encode
failure refuses instead of printing `{}`; F8 the named test gaps. Dropping
the guard's parity claim instead of holding the record was considered and
rejected.

Ruled out: removing `struct Hc` (inventory step 6, a declared follow-up);
`harness run` consulting task session holds (known limit, stated in the
delta); a rune live count (RuneSession carries no pid/boot — cap fails
closed whenever a cap is set).
