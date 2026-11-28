---
id: agent-safety-1
state: verifying
type: feature
base_commit: 1cb4c45a1a07503a17480813bcdbd25f7d141c69
---

# Agent-safety-1

## Intent

agent-safety-1

## Affected Canonical Specs

- `core`

## Acceptance Criteria

- Every command Leif froze (agent send/stop/do/party, ledger) is safe before it unfreezes: agent stop stops only the named seat's live session (a second live session survives, fake-hc tested); unknown agent names refuse with a plain message naming the seats file (no flint fallback); binding digests are compared before every spawn with cast-time and current bindings both named and template included; the harness wait contacts hc and honours its timeout so the advisor poll's shared deadline bounds the round for real (fake-hc tests for launch-handle and deadline paths; one supervised live poll + one live send recorded as pre-fix evidence, both confirmed the review); the poll sends the question once per advisor, takes verdicts from the reply turn (not the transcript's first line), isolates one advisor's error from collected answers, reports errors as errors and timeouts as timeouts, and exits non-zero on failure; seats come from one file ~/.config/tob/tob.toml (seats.toml removed, one parser, one seat type, optional role field, README example moved); roster has zero built-in names (seatFillsRole, preferredCharacter, isValidWorker, glyph table, panel party line, Character.seated removed; a worker is any configured seat; roles come from config, never guessed; cast refuses duplicate and unknown roles and respects the shape); home resolution honours /Users/tob (verified with an empty-HOME run); ledger: explicit work-item field keys the dedup, stored head hash + tob ledger verify catches last-row edits/truncation/forged appends/file replacement, lines hashed as written, torn final line reported with a repair path that never silently rewrites, award sizes fixed in the binary (no --profile read), ledger add removed (tob-only writer), panel+README say unverified until evidence is checked against artifacts; XP sources in difficulty order with quest-done gated on witnessed settled turns pending Leif's rule confirmation; .unobserved exits non-zero; timeouts are options with defaults; README built-versus-designed table matches reality. Tests: casting never reads character state (test fails if it does). No award values changed; independence enforcement stays deferred.

## No-spec Rationale

Not applicable
