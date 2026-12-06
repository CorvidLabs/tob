---
kind: session
id: 2026-12-05-rune-package
aliases: [rune-package]
objective: "Extract the rune session engine into a local SwiftPM package (Packages/RuneCore): RunePTY, RuneSession, RuneSessionPending, RuneParsersDetect, RuneParsersText, RuneScreen, RuneTables, RuneResult move; RuneHarness stays in TobKit (it implements tob's Harness trait and reads seats/templates config); behavior byte-identical, all tests green"
intent_scope: ""
modules: []
stage: plan
stage_status: active
iteration: 1
callers: []
native_change: ""
pr: ""
criteria: [TOB-7]
requirements: []
cases: []
design: []
files: []
observations: []
bugs: []
blockers: []
waiting_on_human: []
run_consents: []
next: Read scoped intent and native status, then choose the next action within the authorized scope.
---
# Extract the rune session engine into a local SwiftPM package (Packages/RuneCore): RunePTY, RuneSession, RuneSessionPending, RuneParsersDetect, RuneParsersText, RuneScreen, RuneTables, RuneResult move; RuneHarness stays in TobKit (it implements tob's Harness trait and reads seats/templates config); behavior byte-identical, all tests green

## Goal

Extract the rune session engine into a local SwiftPM package (Packages/RuneCore): RunePTY, RuneSession, RuneSessionPending, RuneParsersDetect, RuneParsersText, RuneScreen, RuneTables, RuneResult move; RuneHarness stays in TobKit (it implements tob's Harness trait and reads seats/templates config); behavior byte-identical, all tests green

## Where it stands

## Decisions and why

## What was verified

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
