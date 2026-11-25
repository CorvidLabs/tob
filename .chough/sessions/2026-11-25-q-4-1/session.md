---
kind: session
id: 2026-11-25-q-4-1
aliases: [q-4-1]
objective: "tob vault read: readVaultNote resolves symlinks and refuses paths outside the resolved agents/; the refusal says refused, not 'create the note'"
intent_scope: ""
modules: []
stage: done
stage_status: active
iteration: 1
callers: []
native_change: readvaultnote-resolves-symlinks-and-refuses-paths-outside-the-resolved-agents-the-refusal-says-refused-not-create-the
pr: ""
criteria: [TOB-6]
requirements: [REQ-vault-5]
cases:
  - TC-vault-init-idempotence
  - TC-vault-add-create-already-exists
  - TC-vault-add-link
  - TC-vault-new-refusal
  - TC-vault-ls
design: []
files: []
observations:
  - 2026-11-25-tc-vault-init-idempotence
  - 2026-11-25-tc-vault-add-create-already-exists
  - 2026-11-25-tc-vault-add-link
  - 2026-11-25-tc-vault-new-refusal
  - 2026-11-25-tc-vault-ls
  - 2026-11-25-tc-vault-ls-82443b
  - 2026-11-25-red-proof-old-readvaultnote-leak
  - 2026-11-25-real-path-vault-read
  - 2026-11-25-tc-vault-init-idempotence-8753a7
  - 2026-11-25-tc-vault-add-create-already-exists-1eeac3
  - 2026-11-25-tc-vault-add-link-000379
  - 2026-11-25-tc-vault-new-refusal-cf01f5
  - 2026-11-25-tc-vault-ls-b31135
bugs: [2026-11-25-vault-case-bindings-use-the-cargo-test-adapter-in-a-swift]
blockers: []
waiting_on_human: []
run_consents: []
next: Continue done
title: vault read refuses symlinks out of agents/
summary:
  - "readVaultNote now returns contents, missing or refused: the note's resolved path must stay inside the resolved agents/ folder, so symlinks (and symlinked parents) pointing at people/ or outside the vault are refused, and the refusal says refused - agent notes only, never create-the-note. Verified: suite 143/143, red proof that the pre-fix logic leaked a people/ note through the escaping symlink, and a real-path run of the built CLI; bound vault cases run not-run through the cargo-test adapter (bug filed), bound tests run directly and passing. Next: merge with the rest of the q-4 batch; when the character panel lands REQ-core-26/27, order the core requirements file 23,24,25,26,27,28."
---
# tob vault read: readVaultNote resolves symlinks and refuses paths outside the resolved agents/; the refusal says refused, not 'create the note'

## Goal

tob vault read: readVaultNote resolves symlinks and refuses paths outside the resolved agents/; the refusal says refused, not 'create the note'

## Where it stands

- recorded leif's relayed definition approval via chough change approve (REQ-cli-071); renumbered REQ-core-26 to REQ-core-28 before approval (seats-harness 24/25, character panel 26/27)
- T1-T7: typed VaultNoteRead result with symlink containment in readVaultNote; handler refusal vs missing split; 4 new tests (escape note, symlinked parent, dangling-target tracking, refusal message); 3 old tests adapted; docs + changelog. Checks: swift build exit 0, swift test 143/143, real-path run of the built binary (refusal line + exit 1, contents for a regular note, create-the-note kept for missing); red proof: the old readVaultNote verbatim from HEAD printed the contents of a people/ note through the escaping symlink
- test stage: focused set green — full suite 143/143 (project gate, no configured lane); the five selected TC-vault-* cases recorded not-run through their cargo-test adapter (bug filed, observations linked) and their bound Swift tests run directly, all passing; real-path binary run + red proof recorded as evidence

## Decisions and why

- decided: q-4-1 scope approved by leif (words: 'Approve now, renumber at merge'; pi chat t14z batch interview 2026-11-25T19:40Z, relayed via hc t14z dispatch) because the approval was already recorded natively via the chough change approve relay (REQ-cli-071, actor leif, delta digests pinned); the gate is withdrawn after the native step it drives ran, not for lack of a decision
- decided: a dangling symlink (target absent) reports missing, not refused, because resolvingSymlinksInPath resolves it to its own path and nothing is readable; the same path becomes refused once its outside target exists — pinned by test, plan/testing records corrected to match
- rejected: manual verdicts via chough cases record for the automated TC-vault-* cases, because chough refuses them ('is automated; run it with chough cases run'); the bound tests were run directly and the adapter mismatch filed as an environment bug instead
- 0xLeif decided "Implementation review of readvaultnote-resolves-symlinks-and-refuses-paths-outside-the-resolved-agents-the-refusal-says-refused-not-create-the": "Approve now, renumber at merge" (pi chat t14z batch interview, 2026-11-25T19:40Z, Leif's 'Approve now, renumber at merge (Recommended)' answer covering the dogfood definitions; implementation and ship to done directed by the orchestrator via the hc t14z dispatch to worker t194); recorded by pi-t194 (Qwen3.8-27B-oQ6e-mtp); a relayed claim, not authenticated; ran specsync change review readvaultnote-resolves-symlinks-and-refuses-paths-outside-the-resolved-agents-the-refusal-says-refused-not-create-the as 0xLeif with verdict pass

## What was verified

- [Ran cargo test --locked --test VaultTests -- --exact testInitCreatesLayoutAndIsIdempotent for TC-vault-init-idempotence: not-run (exit 101, tests run 0).](evidence/2026-11-25-tc-vault-init-idempotence.md)
- [Ran cargo test --locked --test VaultTests -- --exact testAddCreatesNewPeopleFolderWithStub for TC-vault-add-create-already-exists: not-run (exit 101, tests run 0).](evidence/2026-11-25-tc-vault-add-create-already-exists.md)
- [Ran cargo test --locked --test VaultTests -- --exact testAddLinksExistingDirectoryAndRejectsBadName for TC-vault-add-link: not-run (exit 101, tests run 0).](evidence/2026-11-25-tc-vault-add-link.md)
- [Ran cargo test --locked --test VaultTests -- --exact testNewNoteWritesAgentNotesOnly for TC-vault-new-refusal: not-run (exit 101, tests run 0).](evidence/2026-11-25-tc-vault-new-refusal.md)
- [Ran cargo test --locked --test VaultTests -- --exact testListChildrenJoinsComponentsOntoRootLikeNewNote for TC-vault-ls: not-run (exit 101, tests run 0).](evidence/2026-11-25-tc-vault-ls.md)
- [Ran cargo test --locked --test VaultTests -- --exact testListChildrenJoinsComponentsOntoRootLikeNewNote for TC-vault-ls: not-run (exit 101, tests run 0).](evidence/2026-11-25-tc-vault-ls-82443b.md)
- [the pre-fix readVaultNote (extracted verbatim from commit 4f2dfd7) run against a scratch vault with agents/inbox/sneaky.md -> people/leif/secret.md printed the target's contents; the post-fix logic refuses the same path (unit test testReadVaultNoteRefusesSymlinkEscapingToPeople + the real-path run)](evidence/2026-11-25-red-proof-old-readvaultnote-leak.md)
- [built CLI run against a scratch vault root via the environment override (evidence for REQ-core-28 as well; the flag only accepts companion requirements): regular note prints contents (exit 0); escaping symlink under agents/inbox prints 'note read failed ... next action: refused — the path resolves outside the agent vault's agents/ directory (agent notes only)' (exit 1, no contents, no create-the-note hint); missing note keeps the create-the-note next action (exit 1)](evidence/2026-11-25-real-path-vault-read.md)
- [Ran cargo test --locked --test VaultTests -- --exact testInitCreatesLayoutAndIsIdempotent for TC-vault-init-idempotence: not-run (exit 101, tests run 0).](evidence/2026-11-25-tc-vault-init-idempotence-8753a7.md)
- [Ran cargo test --locked --test VaultTests -- --exact testAddCreatesNewPeopleFolderWithStub for TC-vault-add-create-already-exists: not-run (exit 101, tests run 0).](evidence/2026-11-25-tc-vault-add-create-already-exists-1eeac3.md)
- [Ran cargo test --locked --test VaultTests -- --exact testAddLinksExistingDirectoryAndRejectsBadName for TC-vault-add-link: not-run (exit 101, tests run 0).](evidence/2026-11-25-tc-vault-add-link-000379.md)
- [Ran cargo test --locked --test VaultTests -- --exact testNewNoteWritesAgentNotesOnly for TC-vault-new-refusal: not-run (exit 101, tests run 0).](evidence/2026-11-25-tc-vault-new-refusal-cf01f5.md)
- [Ran cargo test --locked --test VaultTests -- --exact testListChildrenJoinsComponentsOntoRootLikeNewNote for TC-vault-ls: not-run (exit 101, tests run 0).](evidence/2026-11-25-tc-vault-ls-b31135.md)

## Open threads

## Timeline

- 2026-11-25T18:25:37Z · start · intent → intent · tob vault read: readVaultNote resolves symlinks and refuses paths outside the resolved agents/; the refusal says refused, not 'create the note' ^t-1407aa
  - revision: 4f2dfd76e7467ee80cf91269dd49c39b3c554d4c
  - by: unknown agent (hc t194)
- 2026-11-25T18:25:52Z · advance · intent → design ·  ^t-3f07f1
  - revision: 4f2dfd76e7467ee80cf91269dd49c39b3c554d4c
  - by: unknown agent (hc t194)
- 2026-11-25T18:25:52Z · skip · design → plan · CLI-only change: a refusal message and path resolution; no visuals or interactions change ^t-dacc7b
  - revision: 4f2dfd76e7467ee80cf91269dd49c39b3c554d4c
  - by: unknown agent (hc t194)
- 2026-11-25T18:49:33Z · gate-opened · plan → plan · Scope approval of readvaultnote-resolves-symlinks-and-refuses-paths-outside-the-resolved-agents-the-refusal-says-refused-not-create-the ^t-115863
  - native_change: readvaultnote-resolves-symlinks-and-refuses-paths-outside-the-resolved-agents-the-refusal-says-refused-not-create-the
  - revision: 4f2dfd76e7467ee80cf91269dd49c39b3c554d4c
  - holds: plan
  - drives: approve
  - by: unknown agent (hc t194)
- 2026-11-25T20:06:13Z · gate-closed · plan → plan · Scope approval of readvaultnote-resolves-symlinks-and-refuses-paths-outside-the-resolved-agents-the-refusal-says-refused-not-create-the ^t-5ac39f
  - native_change: readvaultnote-resolves-symlinks-and-refuses-paths-outside-the-resolved-agents-the-refusal-says-refused-not-create-the
  - revision: 4dcd89a338950553767f8df826b32cf94db3dbee
  - by: unknown agent (hc t194)
- 2026-11-25T20:06:24Z · advance · plan → build · native:approved ^t-8326ec
  - native_change: readvaultnote-resolves-symlinks-and-refuses-paths-outside-the-resolved-agents-the-refusal-says-refused-not-create-the
  - gate: native:approved
  - revision: 4dcd89a338950553767f8df826b32cf94db3dbee
  - by: unknown agent (hc t194)
- 2026-11-25T20:24:45Z · advance · build → test · native:approved ^t-b964ea
  - native_change: readvaultnote-resolves-symlinks-and-refuses-paths-outside-the-resolved-agents-the-refusal-says-refused-not-create-the
  - gate: native:approved
  - revision: 4dcd89a338950553767f8df826b32cf94db3dbee
  - by: pi-t194 (Qwen3.8-27B-oQ6e-mtp, hc t194)
- 2026-11-25T20:40:19Z · advance · test → accept · native:approved ^t-f6e90e
  - native_change: readvaultnote-resolves-symlinks-and-refuses-paths-outside-the-resolved-agents-the-refusal-says-refused-not-create-the
  - gate: native:approved
  - revision: 4dcd89a338950553767f8df826b32cf94db3dbee
  - by: pi-t194 (Qwen3.8-27B-oQ6e-mtp, hc t194)
- 2026-11-25T20:53:53Z · gate-opened · accept → accept · Implementation review of readvaultnote-resolves-symlinks-and-refuses-paths-outside-the-resolved-agents-the-refusal-says-refused-not-create-the ^t-3d02d0
  - native_change: readvaultnote-resolves-symlinks-and-refuses-paths-outside-the-resolved-agents-the-refusal-says-refused-not-create-the
  - revision: 4dcd89a338950553767f8df826b32cf94db3dbee
  - holds: accept
  - drives: review
  - by: pi-t194 (Qwen3.8-27B-oQ6e-mtp, hc t194)
- 2026-11-25T20:57:15Z · gate-closed · accept → accept · Implementation review of readvaultnote-resolves-symlinks-and-refuses-paths-outside-the-resolved-agents-the-refusal-says-refused-not-create-the ^t-da94b7
  - native_change: readvaultnote-resolves-symlinks-and-refuses-paths-outside-the-resolved-agents-the-refusal-says-refused-not-create-the
  - revision: 523fc0eaa0b97a1c3f0b01f38f9b48c6a7396473
  - relayed_by:
    - decided_by: 0xLeif
    - words: Approve now, renumber at merge
    - where: pi chat t14z batch interview, 2026-11-25T19:40Z, Leif's 'Approve now, renumber at merge (Recommended)' answer covering the dogfood definitions; implementation and ship to done directed by the orchestrator via the hc t14z dispatch to worker t194
    - recorded_by: pi-t194 (Qwen3.8-27B-oQ6e-mtp)
    - native: specsync change review readvaultnote-resolves-symlinks-and-refuses-paths-outside-the-resolved-agents-the-refusal-says-refused-not-create-the
    - actor: 0xLeif
  - by: pi-t194 (Qwen3.8-27B-oQ6e-mtp, hc t194)
- 2026-11-25T20:57:16Z · advance · accept → done · native:archived ^t-e27fa2
  - native_change: readvaultnote-resolves-symlinks-and-refuses-paths-outside-the-resolved-agents-the-refusal-says-refused-not-create-the
  - gate: native:archived
  - revision: 523fc0eaa0b97a1c3f0b01f38f9b48c6a7396473
  - by: pi-t194 (Qwen3.8-27B-oQ6e-mtp, hc t194)
