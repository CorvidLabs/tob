---
kind: session
id: 2026-11-26-2026-11-25-vault-boundary-fixes
aliases: [2026-11-25-vault-boundary-fixes]
objective: "vault boundary fixes (Fable round-4 items 4, 5, 6, 8): index skips symlinked/non-regular notes, readVaultNote TOCTOU re-check, policy-boundary docs, trailing newline"
stage: done
stage_status: archived
iteration: 1
native_change: vault-index-skips-symlinked-and-non-regular-notes-readvaultnote-re-resolves-the-note-path-right-before-opening-it
criteria: [TOB-6, TOB-9]
cases: [TC-vault-index]
observations:
  - 2026-11-26-tc-vault-index
  - 2026-11-26-vault-boundary-red-proof-index-leak
  - 2026-11-26-vault-boundary-real-path-verify
  - 2026-11-26-tc-vault-index-87b135
bugs: [2026-11-25-vault-case-bindings-use-the-cargo-test-adapter-in-a-swift]
closed: 2026-11-26
outcome: done
---
# vault boundary fixes (Fable round-4 items 4, 5, 6, 8): index skips symlinked/non-regular notes, readVaultNote TOCTOU re-check, policy-boundary docs, trailing newline

## Goal

vault boundary fixes (Fable round-4 items 4, 5, 6, 8): index skips symlinked/non-regular notes, readVaultNote TOCTOU re-check, policy-boundary docs, trailing newline

## Where it stands

- intent: Fable round-4 findings on the landed q-4 vault work (full report in the t14z dispatch; items 5, 4, 8, 6), fix round approved by Leif 2026-11-25; this change covers the index symlink bypass, the readVaultNote TOCTOU re-check, the hardlink policy-boundary docs, and the missing trailing newline; criteria TOB-6, TOB-9
- T1-T6: indexEntries now lists regular files only (resourceValues: skip isSymbolicLink or not isRegularFile; a missing value counts as not regular); readVaultNote factors resolve-and-contain into an internal helper and re-checks it at the last instant before the open (TOCTOU re-check); docs/VAULT.md gains the Boundary section (policy gate on a single-user Mac: symlinks caught on read and index, hardlinks pass by design, check-then-open not atomic) and the index bullet's regular-notes-only clause; TobFailuresTests.swift trailing newline added; changelog.d entry written. swift build + swift test green: 148/148.
- test stage: suite 148/148 (project gate; no lane configured); TC-vault-index recorded not-run through its cargo-test adapter (observation linked to the existing adapter bug) and its bound test testSyncRebuildsIndexAndCommitsNewNote run directly and passing; red proof (index leak with the fix stashed) and real-path verification recorded as evidence; the read TOCTOU re-check is pinned at unit level (containment-decision helper test + dangling-to-materialized read test) — the in-call race itself is not deterministically testable and the residual window is documented in the Boundary note

## Decisions and why

- already decided natively: the orchestrator (t14z) recorded the scope approval with chough change approve --actor leif (words 'Dispatch fix round (Recommended)', the selected option label of the structured verdict interview, pi chat t14z 2026-11-26T03:01Z, ask_user_question round 4), --recorded-by pi-t14z; committed as 097ec0c; native state approved, both deltas intact
- qwen38-reviewer decided "Implementation review of vault-index-skips-symlinked-and-non-regular-notes-readvaultnote-re-resolves-the-note-path-right-before-opening-it": "Verdict: pass. No blocking findings (primary + second-family reviews)." (primary review t19k + second-family glm53 review t19m (reports in the reviews scratch dir), 2026-11-26; relayed by pi-t14z); recorded by pi-t14z; a relayed claim, not authenticated; ran specsync change review vault-index-skips-symlinked-and-non-regular-notes-readvaultnote-re-resolves-the-note-path-right-before-opening-it as qwen38-reviewer-agent with verdict pass

## What was verified

- 1 earlier run of the cases below is kept in this story's receipts, not listed here.
- with the indexEntries fix stashed (landed main behaviour), testIndexSkipsSymlinkedAndNonRegularNotes fails: entries are ['regular.md', 'x.md'] and the rebuilt index carries the outside note's title (XCTAssertEqual failed: ("[\"regular.md\", \"x.md\"]") is not equal to ("[\"regular.md\"]"); XCTAssertFalse failed on 'Leif Human Note' in the index content); with the fix in place the test passes ^2026-11-26-vault-boundary-red-proof-index-leak
- built CLI against a scratch vault root (planted agents/inbox/x.md -> ../../people/leif/n.md plus a regular titled note): vault index writes an index whose inbox section lists only '- [Regular Agent Note](inbox/regular.md)' — the outside title is absent (baseline before the fix listed '- [Leif Human Note](inbox/x.md)'); vault read inbox/x.md exits 1 with the refusal line (agent notes only), no contents. Read TOCTOU re-check pinned at unit level: dangling escaping symlink reports missing, and once the outside target exists the read is refused, never contents. ^2026-11-26-vault-boundary-real-path-verify
- Ran cargo test --locked --test VaultTests -- --exact testSyncRebuildsIndexAndCommitsNewNote for TC-vault-index: not-run (exit 101, tests run 0). - e053c166237e; limits: cargo exited 101 before reporting any test result: a build or environment failure, not an assertion about the behavior; inherited environment variables were not recorded ^2026-11-26-tc-vault-index-87b135

## Bugs

- [vault case bindings use the cargo-test adapter in a swift package](../../bugs/2026-11-25-vault-case-bindings-use-the-cargo-test-adapter-in-a-swift.md): open

## Open threads

## Timeline

- 2026-11-26T03:08:38Z · start · intent → intent · vault boundary fixes (Fable round-4 items 4, 5, 6, 8): index skips symlinked/non-regular notes, readVaultNote TOCTOU re-check, policy-boundary docs, trailing newline ^t-083399
  - revision: 8df3e203d9c509a7e2354a6df0461ce0701816d5
  - by: unknown agent (hc t194)
- 2026-11-26T03:09:03Z · advance · intent → design ·  ^t-13d5e9
  - revision: 8df3e203d9c509a7e2354a6df0461ce0701816d5
  - by: pi-t194 (Qwen3.8-27B-oQ6e-mtp, hc t194)
- 2026-11-26T03:09:16Z · advance · design → plan ·  ^t-6c7470
  - revision: 8df3e203d9c509a7e2354a6df0461ce0701816d5
  - by: pi-t194 (Qwen3.8-27B-oQ6e-mtp, hc t194)
- 2026-11-26T03:16:14Z · gate-opened · plan → plan · Scope approval of vault-index-skips-symlinked-and-non-regular-notes-readvaultnote-re-resolves-the-note-path-right-before-opening-it ^t-388649
  - revision: 8df3e203d9c509a7e2354a6df0461ce0701816d5
  - holds: plan
  - drives: approve
  - by: pi-t194 (Qwen3.8-27B-oQ6e-mtp, hc t194)
- 2026-11-26T03:18:29Z · gate-closed · plan → plan · Scope approval of vault-index-skips-symlinked-and-non-regular-notes-readvaultnote-re-resolves-the-note-path-right-before-opening-it ^t-6bbe48
  - revision: 097ec0c7ff6cbb6012a5c3aaf395175dd0e54872
  - by: pi-t194 (Qwen3.8-27B-oQ6e-mtp, hc t194)
- 2026-11-26T03:18:30Z · advance · plan → build · native:approved ^t-3e086d
  - native_change: vault-index-skips-symlinked-and-non-regular-notes-readvaultnote-re-resolves-the-note-path-right-before-opening-it
  - gate: native:approved
  - revision: 097ec0c7ff6cbb6012a5c3aaf395175dd0e54872
  - by: pi-t194 (Qwen3.8-27B-oQ6e-mtp, hc t194)
- 2026-11-26T03:23:27Z · advance · build → test · native:approved ^t-62b76b
  - native_change: vault-index-skips-symlinked-and-non-regular-notes-readvaultnote-re-resolves-the-note-path-right-before-opening-it
  - gate: native:approved
  - revision: 097ec0c7ff6cbb6012a5c3aaf395175dd0e54872
  - by: pi-t194 (Qwen3.8-27B-oQ6e-mtp, hc t194)
- 2026-11-26T03:24:51Z · advance · test → accept · native:approved ^t-5d21db
  - native_change: vault-index-skips-symlinked-and-non-regular-notes-readvaultnote-re-resolves-the-note-path-right-before-opening-it
  - gate: native:approved
  - revision: 097ec0c7ff6cbb6012a5c3aaf395175dd0e54872
  - by: pi-t194 (Qwen3.8-27B-oQ6e-mtp, hc t194)
- 2026-11-26T03:25:11Z · gate-opened · accept → accept · Implementation review of vault-index-skips-symlinked-and-non-regular-notes-readvaultnote-re-resolves-the-note-path-right-before-opening-it ^t-3cb40f
  - native_change: vault-index-skips-symlinked-and-non-regular-notes-readvaultnote-re-resolves-the-note-path-right-before-opening-it
  - revision: 097ec0c7ff6cbb6012a5c3aaf395175dd0e54872
  - holds: accept
  - drives: review
  - by: pi-t194 (Qwen3.8-27B-oQ6e-mtp, hc t194)
- 2026-11-26T06:05:40Z · gate-closed · accept → accept · Implementation review of vault-index-skips-symlinked-and-non-regular-notes-readvaultnote-re-resolves-the-note-path-right-before-opening-it ^t-8853f7
  - native_change: vault-index-skips-symlinked-and-non-regular-notes-readvaultnote-re-resolves-the-note-path-right-before-opening-it
  - revision: f350a4ff2179f9000669f0ecd9ea7622f3b31993
  - relayed_by:
    - decided_by: qwen38-reviewer
    - words: Verdict: pass. No blocking findings (primary + second-family reviews).
    - where: primary review t19k + second-family glm53 review t19m (reports in the reviews scratch dir), 2026-11-26; relayed by pi-t14z
    - recorded_by: pi-t14z
    - summary_digest: 5be974a13ce65ac52bb9961d833868b2c40ef33a976f6806c0a5cc71bb4a8f93
    - list: ddba268f4ad1
    - native: specsync change review vault-index-skips-symlinked-and-non-regular-notes-readvaultnote-re-resolves-the-note-path-right-before-opening-it
    - actor: qwen38-reviewer-agent
  - by: unknown agent (hc t14z)
- 2026-11-26T06:05:41Z · advance · accept → done · native:archived ^t-b64510
  - native_change: vault-index-skips-symlinked-and-non-regular-notes-readvaultnote-re-resolves-the-note-path-right-before-opening-it
  - gate: native:archived
  - revision: f350a4ff2179f9000669f0ecd9ea7622f3b31993
  - by: unknown agent (hc t14z)

Closed 2026-11-26: done.

## Receipts

```yaml
receipts:
  - id: 2026-11-26-tc-vault-index
    claim: "Ran cargo test --locked --test VaultTests -- --exact testSyncRebuildsIndexAndCommitsNewNote for TC-vault-index: not-run (exit 101, tests run 0)."
    result: not-run
    command: cargo test --locked --test VaultTests -- --exact testSyncRebuildsIndexAndCommitsNewNote
    revision: 097ec0c7ff6cbb6012a5c3aaf395175dd0e54872
    environment: local
    content: af88582e9e55e8b8e778ed6b910cde363a37170149f9e13174d515e09c6aeaad
    fingerprint: sha256:e053c166237e096bf7c2fbb6131b596d568641e5cb5bd4c5f45ba92c17f637cd
    case: TC-vault-index
    case_digest: 6ac9ef1c607abe4aaddef037cbe8cf46b708637623854a05872c5bff3d9cd384
    criteria: TOB-9
    requirements: REQ-vault-12
    limitations: "cargo exited 101 before reporting any test result: a build or environment failure, not an assertion about the behavior; inherited environment variables were not recorded"
    observed: 2026-11-26T03:23:51Z
    duration_seconds: 0
    actor: pi-t194 (Qwen3.8-27B-oQ6e-mtp, hc t194)
  - id: 2026-11-26-vault-boundary-real-path-verify
    claim: "built CLI against a scratch vault root (planted agents/inbox/x.md -> ../../people/leif/n.md plus a regular titled note): vault index writes an index whose inbox section lists only '- [Regular Agent Note](inbox/regular.md)' — the outside title is absent (baseline before the fix listed '- [Leif Human Note](inbox/x.md)'); vault read inbox/x.md exits 1 with the refusal line (agent notes only), no contents. Read TOCTOU re-check pinned at unit level: dangling escaping symlink reports missing, and once the outside target exists the read is refused, never contents."
    result: passed
    revision: 097ec0c7ff6cbb6012a5c3aaf395175dd0e54872
    environment: local-macos-arm64
    content: af88582e9e55e8b8e778ed6b910cde363a37170149f9e13174d515e09c6aeaad
    criteria: TOB-6, TOB-9
    requirements: REQ-vault-12, REQ-core-28
    observed: 2026-11-26T03:24:40Z
    actor: pi-t194 (Qwen3.8-27B-oQ6e-mtp, hc t194)
  - id: 2026-11-26-vault-boundary-red-proof-index-leak
    claim: "with the indexEntries fix stashed (landed main behaviour), testIndexSkipsSymlinkedAndNonRegularNotes fails: entries are ['regular.md', 'x.md'] and the rebuilt index carries the outside note's title (XCTAssertEqual failed: (\"[\\\"regular.md\\\", \\\"x.md\\\"]\") is not equal to (\"[\\\"regular.md\\\"]\"); XCTAssertFalse failed on 'Leif Human Note' in the index content); with the fix in place the test passes"
    result: failed
    revision: 097ec0c7ff6cbb6012a5c3aaf395175dd0e54872
    environment: local-macos-arm64
    content: af88582e9e55e8b8e778ed6b910cde363a37170149f9e13174d515e09c6aeaad
    criteria: TOB-9
    requirements: REQ-vault-12
    observed: 2026-11-26T03:24:40Z
    actor: pi-t194 (Qwen3.8-27B-oQ6e-mtp, hc t194)
  - id: 2026-11-26-tc-vault-index-87b135
    claim: "Ran cargo test --locked --test VaultTests -- --exact testSyncRebuildsIndexAndCommitsNewNote for TC-vault-index: not-run (exit 101, tests run 0)."
    result: not-run
    command: cargo test --locked --test VaultTests -- --exact testSyncRebuildsIndexAndCommitsNewNote
    revision: 097ec0c7ff6cbb6012a5c3aaf395175dd0e54872
    environment: local
    content: 61837613284538ae9ea8fce9d9bba19e521b79b66e27e7d78068e426aca7723c
    fingerprint: sha256:e053c166237e096bf7c2fbb6131b596d568641e5cb5bd4c5f45ba92c17f637cd
    case: TC-vault-index
    case_digest: 6ac9ef1c607abe4aaddef037cbe8cf46b708637623854a05872c5bff3d9cd384
    criteria: TOB-9
    requirements: REQ-vault-12
    limitations: "cargo exited 101 before reporting any test result: a build or environment failure, not an assertion about the behavior; inherited environment variables were not recorded"
    observed: 2026-11-26T03:25:11Z
    duration_seconds: 0
    actor: pi-t194 (Qwen3.8-27B-oQ6e-mtp, hc t194)
```
