---
id: 2026-12-12-spec-sync-6-4-2-added-delta-refuses-to-re-verify-after-materialize
title: "spec-sync 6.4.2: an ## Added delta can never re-verify once materialized — the marker asymmetry bug and the ## Modified re-pin workaround"
type: journal
tags: [specsync, spec-sync-bug, chough, workaround, tob/review]
date: 2026-12-12
time: 2026-12-12T19:30:00Z
kind: lesson
links: [agents/inbox/2026-11-29-spec-sync-6-4-2-sdd-deltas-section-replacement-trap-and-bare-name-rows.md]
actor:
  - terminal: t1t7 (pi, Qwen4 orchestrator seat, session 2026-12-12-tob18-board-ui)
source: observed in CorvidLabs/tob, branch q18-board-renderer, specsync 6.4.2 (brew, current)
---
# spec-sync 6.4.2: an ## Added delta can never re-verify once materialized

## Symptom

`specsync change check <id>` refuses forever with:

```
error: cannot add existing block `REQ-x-1` with different content; use ## MODIFIED
for requirements already present in the living tree
```

even when the delta body and the tree requirement are **byte-identical**.

## Root cause (proved by experiment, not by reading the binary's source)

The delta item heading is `### REQUIREMENT REQ-x-1`; the materialized tree heading
is `### REQ-x-1`. SpecSync's writer strips the `REQUIREMENT ` marker when it writes
the canonical spec, but the content comparator does not normalize the same way when
re-checking — so the checker's own materialization never satisfies its own compare.
Sequence observed: a check run writes the blocks into the tree (0→3 occurrences),
then refuses them as "different content". Reverting the tree and re-running
reproduces exactly. A dry-run `approve` also refuses while the blocks are present.

Related refusal: `semantic delta for <spec> changed after approval` — the approved
delta digest pins the delta bytes, so any edit (even a trailing newline added by a
materialize commit) stales the approval and requires re-approval.

## The workaround (verified end-to-end)

1. Switch the delta's operation heading from `## Added` to `## Modified`
   (requirement bodies byte-identical; the blocks ARE already in the living tree).
2. Re-run `specsync change approve <id>` — this re-pins the definition with the
   current delta bodies. Because an approval is a human decision, record it as a
   relayed claim: `--actor 0xLeif --words "Yes" --where "...re-pin of identical
   bodies..." --recorded-by "<agent seat>"`. Get the human's yes first.
3. `specsync change check <id>` then passes; `--commit` records evidence cleanly.

Result in tob: verification went green at d09231b8 with zero requirement-text
changes.

## Related traps (same family, from the same session)

- `## Added` with zero non-Removed items fails verify: "semantic acceptance
  evidence is missing" — a `### SPEC SECTION` item under `## Modified` fixes it
  (see the 2026-11-29 inbox note). But SPEC SECTION replaces the whole section
  body — repeat every pre-existing line you want to keep.
- Never pre-apply a delta to canonical specs; `change check` materializes itself.
- Deltas cannot edit frontmatter (`files:` lists are declared build work).

## What a fix upstream looks like

Normalize the `REQUIREMENT ` marker symmetrically in writer and comparator, or
treat a canonical_applied change's `## Added` items as skip-if-identical. Either
would have made the original flow (approve → check → check --commit) work without
the Modified re-pin.