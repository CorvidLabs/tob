---
kind: session
id: 2026-12-05-rune-package
aliases: [rune-package]
objective: "Extract the rune session engine into a local SwiftPM package (Packages/RuneCore): RunePTY, RuneSession, RuneSessionPending, RuneParsersDetect, RuneParsersText, RuneScreen, RuneTables, RuneResult move; RuneHarness stays in TobKit (it implements tob's Harness trait and reads seats/templates config); behavior byte-identical, all tests green"
stage: plan
stage_status: archived
iteration: 1
criteria: [TOB-7]
closed: 2026-12-06
outcome: closed-without-done
---
# Extract the rune session engine into a local SwiftPM package (Packages/RuneCore): RunePTY, RuneSession, RuneSessionPending, RuneParsersDetect, RuneParsersText, RuneScreen, RuneTables, RuneResult move; RuneHarness stays in TobKit (it implements tob's Harness trait and reads seats/templates config); behavior byte-identical, all tests green

## Goal

Extract the rune session engine into a local SwiftPM package (Packages/RuneCore): RunePTY, RuneSession, RuneSessionPending, RuneParsersDetect, RuneParsersText, RuneScreen, RuneTables, RuneResult move; RuneHarness stays in TobKit (it implements tob's Harness trait and reads seats/templates config); behavior byte-identical, all tests green

## Where it stands

## Decisions and why

- Closed without done: superseded: the RuneCore extraction shipped through PR #87 (merged as 581f056 on main); this checkout's copy of the session was left active when the work moved to its own checkout and PR — closing it so the active pointer is honest

## What was verified

## Bugs

None.

## Open threads

## Timeline

- 2026-12-05T16:49:38Z · start · intent → intent · Extract the rune session engine into a local SwiftPM package (Packages/RuneCore): RunePTY, RuneSession, RuneSessionPending, RuneParsersDetect, RuneParsersText, RuneScreen, RuneTables, RuneResult move; RuneHarness stays in TobKit (it implements tob's Harness trait and reads seats/templates config); behavior byte-identical, all tests green ^t-134e43
  - revision: f66da3ded59a86b1011b1f70cebe0b522090085b
  - by: unknown agent (hc t14z)
- 2026-12-05T16:49:43Z · skip · intent → design · a SwiftPM package extraction is code motion with no visual surface; the design is fixed by the seam analysis (session engine out, trait adapter stays) ^t-25ff36
  - revision: f66da3ded59a86b1011b1f70cebe0b522090085b
  - by: unknown agent (hc t14z)
- 2026-12-05T16:52:19Z · advance · design → plan ·  ^t-1860d6
  - revision: f0dc7073094940c6bf250b4ea9bb519746bafb4b
  - by: unknown agent (hc t14z)

Closed 2026-12-06: closed-without-done.

## Receipts

```yaml
receipts: []
```
