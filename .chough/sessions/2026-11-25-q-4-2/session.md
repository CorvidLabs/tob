---
kind: session
id: 2026-11-25-q-4-2
aliases: [q-4-2]
objective: "tob vault index: the title fallback drops the .md extension from the file name, not one character"
intent_scope: ""
modules: []
stage: done
stage_status: active
iteration: 1
callers: []
native_change: vault-index-title-fallback-drops-the-md-extension-not-one-character
pr: ""
criteria: [TOB-1]
requirements: [REQ-vault-12]
cases: [TC-vault-index]
design: []
files: []
observations:
  - 2026-11-25-tc-vault-index
  - 2026-11-25-q42-real-path-index-fallback
  - 2026-11-25-q42-red-proof-one-char-fallback
  - 2026-11-25-tc-vault-index-efc748
bugs: [2026-11-25-vault-case-bindings-use-the-cargo-test-adapter-in-a-swift]
blockers: []
waiting_on_human: []
run_consents: []
next: Continue done
title: "vault index fallback: drop .md, not a character"
summary:
  - "The index title fallback trimmed one character instead of the .md extension, so an untitled 'My Note.md' indexed as 'My Note.m'. Vault.title(ofFile:) now drops exactly the .md suffix, keeping the empty-name guard. Verified: new test red before ('My Note.m') and green after, front-matter title still wins, end-to-end indexEntries check, suite 144/144, and a real-path run of the built CLI writing '- [My Note](inbox/My Note.md)'. TC-vault-index runs not-run through the cargo-test adapter (bug filed in q-4-1), bound test run directly and passing. Next: q-4-3 (the YAML-quotes title fix, declared dependent on this one)."
---
# tob vault index: the title fallback drops the .md extension from the file name, not one character

## Goal

tob vault index: the title fallback drops the .md extension from the file name, not one character

## Where it stands

- recorded leif's relayed definition approval via chough change approve (REQ-cli-071)
- T1-T5: one-character fix at Vault.swift title(ofFile:) (dropLast() -> dropLast(3)); new test testIndexTitleFallbackDropsTheMdExtensionNotOneCharacter (real temp files, real function, end-to-end indexEntries); swift build + swift test green (144/144); red proof: with the fix stashed the new test fails with 'My Note.m' / 'note.m' / '.m'; real-path run of the built CLI against a scratch vault writes the index line '- [My Note](inbox/My Note.md)'; docs/VAULT.md index bullet and changelog.d entry written
- test stage: suite 144/144 (project gate); TC-vault-index recorded not-run through its cargo-test adapter (observation linked to the adapter bug) and its bound test testSyncRebuildsIndexAndCommitsNewNote run directly and passing; real-path and red proof recorded as evidence

## Decisions and why

- decided: q-4-2 scope approved by leif (words: 'Approve now, renumber at merge'; pi chat t14z batch interview 2026-11-25T19:40Z, relayed via hc t14z dispatch) because the approval was already recorded natively via the chough change approve relay (REQ-cli-071, actor leif, delta digests pinned); the gate is withdrawn after the native step it drives ran, not for lack of a decision
- 0xLeif decided "Implementation review of vault-index-title-fallback-drops-the-md-extension-not-one-character": "Approve now, renumber at merge" (pi chat t14z batch interview, 2026-11-25T19:40Z, Leif's 'Approve now, renumber at merge (Recommended)' answer covering the dogfood definitions; implementation and ship to done directed by the orchestrator via the hc t14z dispatch to worker t194); recorded by pi-t194 (Qwen3.8-27B-oQ6e-mtp); a relayed claim, not authenticated; ran specsync change review vault-index-title-fallback-drops-the-md-extension-not-one-character as 0xLeif with verdict pass

## What was verified

- [Ran cargo test --locked --test VaultTests -- --exact testSyncRebuildsIndexAndCommitsNewNote for TC-vault-index: not-run (exit 101, tests run 0).](evidence/2026-11-25-tc-vault-index.md)
- [built CLI against a scratch vault root: untitled note 'My Note.md' in agents/inbox; the CLI's vault index wrote agents/index.md listing '- \[My Note\](inbox/My Note.md)' (extension dropped, not one character); pre-fix the same run listed '\[My Note.m\](inbox/My Note.md)' (caught on the first run with the stale binary, re-verified after rebuild)](evidence/2026-11-25-q42-real-path-index-fallback.md)
- [with the fix stashed (old one-character trim), testIndexTitleFallbackDropsTheMdExtensionNotOneCharacter fails: 'My Note.m' != 'My Note', 'note.m' != 'note', '.m' != '.md'; fix restored from stash, test green](evidence/2026-11-25-q42-red-proof-one-char-fallback.md)
- [Ran cargo test --locked --test VaultTests -- --exact testSyncRebuildsIndexAndCommitsNewNote for TC-vault-index: not-run (exit 101, tests run 0).](evidence/2026-11-25-tc-vault-index-efc748.md)

## Open threads

## Timeline

- 2026-11-25T18:52:25Z · start · intent → intent · tob vault index: the title fallback drops the .md extension from the file name, not one character ^t-235709
  - revision: c439d774990d1b45c75cbc2e3f60ef5c162b0db6
  - by: unknown agent (hc t194)
- 2026-11-25T18:52:25Z · advance · intent → design ·  ^t-6c429c
  - revision: c439d774990d1b45c75cbc2e3f60ef5c162b0db6
  - by: unknown agent (hc t194)
- 2026-11-25T18:52:25Z · skip · design → plan · CLI-only change: an index title string; no visuals or interactions change ^t-ad0efc
  - revision: c439d774990d1b45c75cbc2e3f60ef5c162b0db6
  - by: unknown agent (hc t194)
- 2026-11-25T18:56:10Z · gate-opened · plan → plan · Scope approval of vault-index-title-fallback-drops-the-md-extension-not-one-character ^t-b24659
  - native_change: vault-index-title-fallback-drops-the-md-extension-not-one-character
  - revision: c439d774990d1b45c75cbc2e3f60ef5c162b0db6
  - holds: plan
  - drives: approve
  - by: unknown agent (hc t194)
- 2026-11-25T20:06:54Z · gate-closed · plan → plan · Scope approval of vault-index-title-fallback-drops-the-md-extension-not-one-character ^t-503366
  - native_change: vault-index-title-fallback-drops-the-md-extension-not-one-character
  - revision: 4dcd89a338950553767f8df826b32cf94db3dbee
  - by: pi-t194 (Qwen3.8-27B-oQ6e-mtp, hc t194)
- 2026-11-25T20:06:54Z · advance · plan → build · native:approved ^t-e94c06
  - native_change: vault-index-title-fallback-drops-the-md-extension-not-one-character
  - gate: native:approved
  - revision: 4dcd89a338950553767f8df826b32cf94db3dbee
  - by: pi-t194 (Qwen3.8-27B-oQ6e-mtp, hc t194)
- 2026-11-25T21:02:22Z · advance · build → test · native:approved ^t-7a60f8
  - native_change: vault-index-title-fallback-drops-the-md-extension-not-one-character
  - gate: native:approved
  - revision: bc5e6e09f24279aece9a9e12cc9d2f92abbf844e
  - by: pi-t194 (Qwen3.8-27B-oQ6e-mtp, hc t194)
- 2026-11-25T21:03:38Z · advance · test → accept · native:approved ^t-f569d0
  - native_change: vault-index-title-fallback-drops-the-md-extension-not-one-character
  - gate: native:approved
  - revision: bc5e6e09f24279aece9a9e12cc9d2f92abbf844e
  - by: pi-t194 (Qwen3.8-27B-oQ6e-mtp, hc t194)
- 2026-11-25T21:04:00Z · gate-opened · accept → accept · Implementation review of vault-index-title-fallback-drops-the-md-extension-not-one-character ^t-46296b
  - native_change: vault-index-title-fallback-drops-the-md-extension-not-one-character
  - revision: bc5e6e09f24279aece9a9e12cc9d2f92abbf844e
  - holds: accept
  - drives: review
  - by: pi-t194 (Qwen3.8-27B-oQ6e-mtp, hc t194)
- 2026-11-25T21:04:47Z · gate-closed · accept → accept · Implementation review of vault-index-title-fallback-drops-the-md-extension-not-one-character ^t-555a3a
  - native_change: vault-index-title-fallback-drops-the-md-extension-not-one-character
  - revision: 8fe0cec8600031a38b11dd4529ccd62dc54257e8
  - relayed_by:
    - decided_by: 0xLeif
    - words: Approve now, renumber at merge
    - where: pi chat t14z batch interview, 2026-11-25T19:40Z, Leif's 'Approve now, renumber at merge (Recommended)' answer covering the dogfood definitions; implementation and ship to done directed by the orchestrator via the hc t14z dispatch to worker t194
    - recorded_by: pi-t194 (Qwen3.8-27B-oQ6e-mtp)
    - native: specsync change review vault-index-title-fallback-drops-the-md-extension-not-one-character
    - actor: 0xLeif
  - by: pi-t194 (Qwen3.8-27B-oQ6e-mtp, hc t194)
- 2026-11-25T21:04:48Z · advance · accept → done · native:archived ^t-fbcf22
  - native_change: vault-index-title-fallback-drops-the-md-extension-not-one-character
  - gate: native:archived
  - revision: 8fe0cec8600031a38b11dd4529ccd62dc54257e8
  - by: pi-t194 (Qwen3.8-27B-oQ6e-mtp, hc t194)
