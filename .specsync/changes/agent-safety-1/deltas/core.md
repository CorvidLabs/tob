---
change: agent-safety-1
module: core
---

# Deltas — core

## Modified

### REQUIREMENT REQ-core-27

The seats config SHALL be `~/.config/tob/tob.toml` (`TOB_SEATS` override): the
change removes `seats.toml`, SeatsConfig's second parser and the duplicate seat
type; seats SHALL accept an optional `role` field; `tob seat`, `tob harness run`,
`tob agent` and `tob party` SHALL read the same seats. A leftover `seats.toml`
SHALL be refused with a plain migration hint, never silently ignored. All tob path
resolution SHALL honour `$HOME`. The roster SHALL contain no built-in names:
`seatFillsRole`, `preferredCharacter`, `isValidWorker`, the glyph table, the panel
party line and `Character.seated` SHALL be removed; a subquest worker SHALL be any
configured seat; a role SHALL come from the config and SHALL NOT be guessed from a
name; cast SHALL respect the shape and SHALL refuse duplicate and unknown roles.

Acceptance Criteria:
- The seats config is `~/.config/tob/tob.toml` (`TOB_SEATS` override); `seats.toml`
  is removed with SeatsConfig's second parser and the duplicate seat type; seats gain
  an optional `role` field; `tob seat`, `tob harness run`, `tob agent` and `tob party`
  read the same seats.
- A leftover `seats.toml` is refused with a plain migration hint, never silently
  ignored; all path resolution honours `$HOME` (empty-HOME run renders an empty
  roster, prints the pointer, exits 0).
- The roster has zero built-in names: `seatFillsRole`, `preferredCharacter`,
  `isValidWorker`, the glyph table, the panel party line and `Character.seated` are
  removed; a subquest worker is any configured seat; a role comes from the config and
  is never guessed from a name; cast respects the shape and refuses duplicate and
  unknown roles.

## Added

### REQUIREMENT REQ-core-36

Agent driving SHALL be scoped and honest: `tob agent <name> stop` SHALL stop only
that seat's live session; an unknown agent name SHALL refuse with a plain message
naming the seats file; the backend SHALL be picked from the seat's `harness` field;
a seat SHALL spawn only when it has no live session; the text SHALL be sent exactly
once; a seat with no template SHALL refuse; `.unobserved` SHALL exit non-zero;
unknown quests SHALL print why; timeouts SHALL be options with defaults.

Acceptance Criteria:
- `tob agent <name> stop` stops only that seat's live session; a second live session
  survives (pinned by test against a fake `hc` executable).
- An unknown agent name refuses with a plain message naming the seats file — no
  fallback recipient.
- The backend is picked from the seat's `harness` field; an unimplemented one refuses.
- A seat spawns only when it has no live session; the text is sent exactly once; a
  seat with no template refuses instead of handing task text to `hc run`.
- `.unobserved` exits non-zero; `do quest` on an unknown quest prints why; timeouts
  are options with defaults.

### REQUIREMENT REQ-core-37

`HerdrHarness.wait` SHALL contact `hc` and honour its timeout, so the advisor
poll's shared round deadline SHALL bound the whole round. The poll SHALL send the
question once per advisor, SHALL take verdicts from the reply to that advisor's
turn, SHALL isolate one advisor's error from answers already collected, SHALL
report errors as errors and timeouts as timeouts, SHALL treat blocked/no-turn as
not a verdict, and SHALL exit non-zero when the round fails. Help text and docs
SHALL name it an advisor poll; there SHALL be no lead turn and no decision.

Acceptance Criteria:
- `HerdrHarness.wait` contacts `hc` and honours its timeout; blocking is not buried
  inside `send`; the poll's shared round deadline bounds the whole round.
- Tests drive the real `HerdrHarness` against a fake `hc` executable for the
  launch-handle and deadline paths.
- The poll sends the question once per advisor; verdicts come from the reply to that
  advisor's turn, never the transcript's first line; one advisor's error preserves
  answers already collected; errors report as errors and timeouts as timeouts;
  blocked/no-turn is not a verdict; a failed round exits non-zero.
- Help text and docs name it an advisor poll; no lead turn, no decision.

### REQUIREMENT REQ-core-38

The ledger SHALL be written by tob alone: `tob ledger add` SHALL be removed and
`tob ledger verify` SHALL check the stored head hash against last-row edits,
truncation, forged appends and file replacement. Events SHALL carry an explicit
work-item field with dedup on (beneficiary, kind, work item); lines SHALL be
hashed as written; a torn final line SHALL be reported and repaired without silent
rewrite. Award sizes SHALL be fixed in the binary; the panel and README SHALL say
"unverified" until evidence is cross-checked against artifacts. Binding digests
(including `template`) SHALL be compared before every spawn with both bindings
named on refusal. XP SHALL stay display-only, and a test SHALL fail if casting
ever reads character state.

Acceptance Criteria:
- `tob ledger add` is removed; only tob writes ledger rows for events it witnesses;
  `tob ledger verify` checks the stored head hash and catches last-row edits,
  truncation, forged appends and file replacement.
- Events carry an explicit work-item field; dedup keys on (beneficiary, kind, work
  item); lines are hashed as written; a torn final line is reported and repaired
  without silent rewrite and must not brick `tob agent status`.
- Award sizes are fixed in the binary, never read from `--profile`; until evidence is
  cross-checked against artifacts the panel and README say "unverified".
- Binding digests (including `template`) are compared before every spawn; refusal
  names the cast-time and current bindings.
- XP stays display-only; a test fails if casting ever reads character state.
