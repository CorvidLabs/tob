---
change: agent-safety-1
artifact: requirements
---

# Requirements

This change amends REQ-core-27 (seats path) and adds safety requirements for the
agent-driving, advisor-poll, cast and ledger surfaces landed in party-cast-1.

### REQ-core-27 (amended)

The seats config path becomes `~/.config/tob/tob.toml` (`TOB_SEATS` override).
`seats.toml` is removed together with SeatsConfig's second parser and the duplicate
seat type; seats gain an optional `role` field; `tob seat`, `tob harness run`,
`tob agent` and `tob party` read the same seats. A leftover `seats.toml` is refused
with a plain migration hint, never silently ignored. All path resolution honours
`$HOME`. The roster keeps zero built-in names: no `seatFillsRole`, `preferredCharacter`,
`isValidWorker`, glyph table, panel party line, or `Character.seated`; a subquest
worker is any configured seat; a role comes from the config and is never guessed from
a name; cast respects the shape and refuses duplicate and unknown roles.

### REQ-core-36 — Agent driving is scoped and honest

`tob agent <name> stop` stops only that seat's live session (a second live session
survives, pinned by test against a fake `hc` executable). An unknown agent name
refuses with a plain message naming the seats file — no fallback recipient. The
backend is picked from the seat's `harness` field and an unimplemented one refuses.
A seat spawns only when it has no live session; the text is sent exactly once; a seat
with no template refuses instead of handing task text to `hc run` as a command.
`.unobserved` exits non-zero. `do quest` on an unknown quest prints why. Timeouts are
options with defaults, never fixed constants.

### REQ-core-37 — The harness wait is real

`HerdrHarness.wait` contacts `hc` and honours its timeout; blocking is not buried
inside `send`. The advisor poll's shared round deadline bounds the whole round for
real. Tests drive the real `HerdrHarness` against a fake `hc` executable for the
launch-handle and deadline paths. The poll sends the question once per advisor, takes
each verdict from the reply to that advisor's turn (never the first line of a whole
transcript), isolates one advisor's error from answers already collected, reports
errors as errors and timeouts as timeouts, treats blocked/no-turn as not-a-verdict,
and exits non-zero when the round fails. In help text and docs it is named an advisor
poll; there is no lead turn and no decision (the §9.3 council waits for the quest
board).

### REQ-core-38 — The ledger is written by tob alone and verifies itself

`tob ledger add` is removed: only tob writes ledger rows, for events it witnesses.
` tob ledger verify` checks the stored head hash and catches last-row edits,
truncation, forged appends and file replacement. Events carry an explicit work-item
field and the dedup keys on (beneficiary, kind, work item). Lines are hashed as
written. A torn final line is reported with a repair path that never rewrites history
silently and must not brick `tob agent status`. Award sizes are fixed in the binary —
never read from `--profile`. Until evidence is checked against artifacts, the panel
and README say "unverified" in plain words. Binding digests (including `template`)
are compared before every spawn; refusal names the cast-time and current bindings.
XP stays display-only, and a test fails if casting ever reads character state.

Acceptance Criteria:
- Fake-hc test: a second live session survives `tob agent <name> stop`.
- Fake-hc test: unknown name refuses naming the seats file; no flint fallback.
- Fake-hc tests drive HerdrHarness launch-handle and deadline paths (the fake honours
  the timeout the real backend now honours).
- Supervised live re-run: one poll and one send produce honest verdicts/honest
  failures with non-zero exits on failure.
- Empty-HOME run: roster empty, pointer printed, exit 0; no real-ledger read.
- Ledger verify catches each of: last-row edit, truncation, forged append, replaced file.
- Casting test fails if character state is read.
