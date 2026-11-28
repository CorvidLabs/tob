# Plan — agent-safety-1

## Approach
Six worker scopes over one branch, dispatched largest-risk first:
1. w-harness (B3 + poll): HerdrHarness.wait contacts hc and honours its timeout
   (fake-hc executable tests for launch-handle + deadline paths); advisor poll sends
   once per advisor, verdicts from the reply turn, per-advisor error isolation, honest
   error/timeout/no-turn reporting, non-zero exit on failure; council renamed advisor
   poll in help/docs.
2. w-agent-cli (B1 + B2 + driving): stop scoped to the named seat's session; unknown
   name refuses naming the seats file; backend picked from the seat's harness field
   (unimplemented refuses); spawn only without a live session; text sent once;
   no-template refusal; .unobserved exits non-zero; do quest unknown-quest reason;
   timeouts as options with defaults.
3. w-toml (decision 1 + roster): one seats file ~/.config/tob/tob.toml (seats.toml +
   second parser + duplicate seat type removed; optional role; README example moved);
   every built-in name removed (seatFillsRole, preferredCharacter, isValidWorker,
   glyph table, panel party line, Character.seated, do-quest flint default); cast
   respects the shape, refuses duplicate/unknown roles; $HOME honoured everywhere.
4. w-ledger (B4 + XP shape): work-item field + dedup on it; stored head hash +
   tob ledger verify; hash-as-written; torn-final-line repair that reports without
   silent rewrite; award sizes fixed in binary; ledger add removed (tob-only writer);
   panel/README say unverified until evidence cross-check exists.
5. w-cast (B5 + smaller): binding digests (incl. template) compared before every
   spawn, refusal names both bindings; party name sanitized as a file name; session
   store lock; casting-never-reads-character-state test.
6. w-readme: built-versus-designed table + command table match shipped reality.

Order: 1-3 parallel (disjoint files), then 4-5, then 6. Each fix lands with its
proving test. Full suite green per commit.

## Out of scope
Subquest-done XP rule (Leif unconfirmed), award value changes, review-independence
enforcement, GitHub CI-evidence access, the section 9.3 quest-board council, the
deferred list.

## Steps
LIVE runs recorded (done, pre-fix) -> workers 1-6 -> specsync verification ->
supervised live re-runs of one poll + one send + one scoped stop -> scoped review ->
Leif sees the party-cast-1 definition annotation + agent-safety-1 -> external
re-review -> unfreeze.

## Risks
HerdrHarness.wait semantics change touches every caller (tests updated same commit);
tob.toml migration must not strand Leif's existing seats.toml (reader refuses with a
migration hint rather than silently empty); fake-hc tests must drive the REAL
HerdrHarness path, not a mock harness.

## Constraints consulted
Leif's brief 2026-11-28 (verbatim source of scope); Fable review fable-party.md
(blockers B1-B5, LIVE items, smaller items); party design section 9.2 (name-first
command shape) and 9.3 (poll is a stand-in, no decision); TOB-6 (refusals name what
is missing); standing XP rules; hands-off list.
