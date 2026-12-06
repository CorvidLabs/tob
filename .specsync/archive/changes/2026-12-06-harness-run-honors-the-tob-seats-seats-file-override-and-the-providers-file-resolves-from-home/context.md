---
change: harness-run-honors-the-tob-seats-seats-file-override-and-the-providers-file-resolves-from-home
artifact: context
---

# Context

`tob harness run <seat>` and `tob seat show <seat>` resolved against the default
config home and dropped the process environment, so the documented `TOB_SEATS`
seats-file override was ignored on the run path. `SeatsConfig.resolve` then
passed that same override into `providers(inHome:env:)`, which reads its
argument as the providers file: a `TOB_SEATS`-pointed roster became the
providers path, no `[providers.*]` table was found in it, and every seat
refused as unknown-provider.

How it was noticed: a rune-bound seat could not be run at all while answering
how the rune backend works, and the fresh-Mac roster check found the same
refusal on every seat of an override roster.

What is settled here:

- The providers file resolves from the config home (which follows
  `TOB_CONFIG_HOME`) like every other lookup. The interim `TOB_PROVIDERS` read
  from the branch's first commit is dropped: no test and no document ever
  referenced it.
- Only the seats-file override reaches a resolver. `TOB_HARNESS`, `TOB_SEAT`
  and every other variable still change nothing (REQ-core-25, TOB-5).
- `tob onboard` writes `provider` and `runtime` on every seat of the template,
  so a fresh roster is harness-run-capable without a hand edit.
- Rejected: keeping `TOB_PROVIDERS` as a second override. It shipped in the
  first commit of this branch, was never documented or tested, and it split
  one setting into two.

Not recorded, and why: `specsync change answer` refuses with "workflow-v2
baseline cutoff must be an ancestor of its introduction's first parent", so
the interview cannot be written into this change. The intended answers are the
acceptance criteria below, `public_contract` = yes (the run path's behaviour
and `SeatConfig.resolve`'s signature both change) and `architecture_risk` = no
(no architecture, persisted data or security boundary moves; the files span
`Sources/TobKit` and `Sources/tob` but the seats domain does not). The blocker
is recorded in the session checkpoint, not here.