---
kind: session
id: 2026-11-22-vault
aliases: [vault]
objective: "tob vault: one vault at home, tob notes retired into it"
intent_scope: ""
modules: []
stage: build
stage_status: active
iteration: 1
callers: []
native_change: tob-vault
pr: ""
criteria: [TOB-8, TOB-2, TOB-6, TOB-9]
requirements: [REQ-vault-5]
cases: []
design: []
files: []
observations: []
bugs: []
blockers: []
waiting_on_human: []
run_consents: []
next: "Build tob-vault: merge feat/tob-vault, retire tob notes + ObsidianClient, repoint context/env, docs, cases"
---
# tob vault: one vault at home, tob notes retired into it

## Goal

tob vault: one vault at home, tob notes retired into it

## Where it stands

- Scope approval of tob-vault closed by Leif via the lead's relay; both open questions answered (briefing -> agents/, search dropped; env -> the one-vault root)

## Decisions and why

- 0xLeif decided "Scope approval of tob-vault": "Approve the scope" (Claude Code session with Claude, 2026-11-21 about 9:15 PM MST: Leif's answer to the multiple-choice scope question for tob-vault, given together with his answers on tob context ("Point briefing at agents/, drop search (Recommended)") and tob env (the one-vault root), which the core delta now carries); recorded by Claude (Claude Code, hc t91); a relayed claim, not authenticated; ran specsync change approve tob-vault as 0xLeif

## What was verified

## Open threads

- tob context's personal-vault search and recent-notes section read the personal vault, which becomes people/leif under the one-vault design, so agents must not read it: remove both from tob context, or repoint them at the agent vault (agents/ only)? (resolved: Leif, 2026-11-21 ~9:15 PM MST (multiple choice, Claude Code): "Point briefing at agents/, drop search (Recommended)")
- tob env's vault line: print the one-vault root (the home Vault directory via TobKit vaultRoot, replacing lifeNotesVault), or keep printing the old personal vault path? (resolved: Leif, 2026-11-21 ~9:15 PM MST (multiple choice, Claude Code): "Show <redacted:home-path> (Recommended)", the option to show the new one-vault root)
- What happens to tob context's personal-vault briefing (recent notes) and tob context search, which read the vault that becomes people/leif? (resolved: Leif, 2026-11-21 ~9:15 PM MST (multiple choice, Claude Code): "Point briefing at agents/, drop search (Recommended)")
- Should tob env's vault line show the new one-vault root or keep the old personal-vault path? (resolved: Leif, 2026-11-21 ~9:15 PM MST (multiple choice, Claude Code): "Show <redacted:home-path> (Recommended)", the option to show the new one-vault root)

## Timeline

- 2026-11-22T03:53:15Z · start · intent → intent · vault ^t-28a5ca
  - revision: 62840dba325f3e79e4c002b5cf4b0ced7f5ede09
  - by: unknown agent (hc t12f)
- 2026-11-22T04:27:59Z · gate-opened · intent → intent · Scope approval of tob-vault ^t-4c4194
  - native_change: tob-vault
  - revision: 03c9aade987c3c54763c2b8a7daa1b675e3dda41
  - holds: plan
  - drives: approve
  - by: unknown agent (hc t12f)
- 2026-11-22T04:45:06Z · direct-native-write · intent → intent · tob-vault's lifecycle records changed outside Chough: state.json changed; state stays draft ^t-e0d2c3
  - native_change: tob-vault
  - revision: e862b6c6a0ecffb560cc143557e613694af0ac8f
  - direct_write:
    - change: tob-vault
    - files:
      - state.json: changed
    - before_state: draft
    - after_state: draft
  - by: claude-code (hc t91)
- 2026-11-22T04:45:06Z · gate-closed · intent → intent · Scope approval of tob-vault ^t-d92e1e
  - native_change: tob-vault
  - revision: e862b6c6a0ecffb560cc143557e613694af0ac8f
  - relayed_by:
    - decided_by: 0xLeif
    - words: Approve the scope
    - where: Claude Code session with Claude, 2026-11-21 about 9:15 PM MST: Leif's answer to the multiple-choice scope question for tob-vault, given together with his answers on tob context ("Point briefing at agents/, drop search (Recommended)") and tob env (the one-vault root), which the core delta now carries
    - recorded_by: Claude (Claude Code, hc t91)
    - native: specsync change approve tob-vault
    - actor: 0xLeif
  - by: claude-code (hc t91)
- 2026-11-22T04:45:35Z · advance · intent → design ·  ^t-ddd1c5
  - native_change: tob-vault
  - revision: 38c306137d96c7dcb273b77f516adb637dd4430a
  - by: unknown agent (hc t12f)
- 2026-11-22T04:45:35Z · skip · design → plan · no visual change: CLI behaviour only ^t-928f2c
  - native_change: tob-vault
  - revision: 38c306137d96c7dcb273b77f516adb637dd4430a
  - by: unknown agent (hc t12f)
- 2026-11-22T04:45:35Z · advance · plan → build · native:approved ^t-854102
  - native_change: tob-vault
  - gate: native:approved
  - revision: 38c306137d96c7dcb273b77f516adb637dd4430a
  - by: unknown agent (hc t12f)
