---
kind: evidence
id: 2026-11-25-red-proof-old-readvaultnote-leak
aliases: []
claim: the pre-fix readVaultNote (extracted verbatim from commit 4f2dfd7) run against a scratch vault with agents/inbox/sneaky.md -> people/leif/secret.md printed the target's contents; the post-fix logic refuses the same path (unit test testReadVaultNoteRefusesSymlinkEscapingToPeople + the real-path run)
result: failed
evidence_kind: product-test
revision: 4dcd89a338950553767f8df826b32cf94db3dbee
content: 166257e6e20e6b24a84ddcbfbeeff21e43dc1bb0bba498470a5f333f067f6f89
environment: local-macos-arm64
criteria: [TOB-6]
requirements: [REQ-vault-5]
contracts: []
limitations: []
observed: 2026-11-25T20:36:35Z
actor:
  - terminal: t194
---
**the pre-fix readVaultNote (extracted verbatim from commit 4f2dfd7) run against a scratch vault with agents/inbox/sneaky.md -> people/leif/secret.md printed the target's contents; the post-fix logic refuses the same path (unit test testReadVaultNoteRefusesSymlinkEscapingToPeople + the real-path run).**

Recorded as failed in local-macos-arm64 at revision 4dcd89a33895, observed 2026-11-25T20:36:35Z.

## Key failing lines

- OLD LOGIC LEAK: printed contents of people/leif/secret.md -> 'human note'
