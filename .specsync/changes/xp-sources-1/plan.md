# Plan — xp-sources-1

## Approach
Tob becomes the ledger's writer at witness time, four sources in difficulty
order:
1. Settled agent turns: agent do quest records a completion row on a settled
   done (seat + quest id as work_item) — the record call lives where the
   outcome settles, so only real settles pay.
2. Quest/subquest done (witnessed-turn rule, Leif-confirmed): quest done / sub
   done checks the session store + ledger for a witnessed settled turn by the
   claiming seat on that quest; witnessed pays, bare sub-done records a 0-XP
   unwitnessed row.
3. Review verdicts: the advisor poll / review turns record which turn reviewed
   what (work_item names the reviewed seat + artifact); pays the reviewer only
   when the reviewed work belongs to a different seat.
4. CI results: shell out to gh (gh run list / gh api), no new token; green runs
   with new tests pay the authoring seat; gh unavailable = honest n/a.

## Out of scope
Award value changes; XP influencing dispatch/casting (display-only forever);
independence enforcement; a second ledger.

## Steps
Workers: w-writer (sources 1+2 + witnessed-turn rule + tests), w-review-xp
(source 3 + poll wiring), w-ci (source 4 gh shell + tests), then README.

## Risks
Double-pay across sources (dedup on work_item guards); witnessed-turn lookup
must read the durable session store, not memory; gh output parsing is
best-effort and fails honest.

## Constraints consulted
Leif's interview answers 2026-11-28; the brief's standing XP rules;
fable-rpg/astra-rpg advisor rulings (ledger is the award source; chat never
counts; counterparty rule).
