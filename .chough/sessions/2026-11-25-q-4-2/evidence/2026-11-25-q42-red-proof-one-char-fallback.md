---
kind: evidence
id: 2026-11-25-q42-red-proof-one-char-fallback
aliases: []
claim: "with the fix stashed (old one-character trim), testIndexTitleFallbackDropsTheMdExtensionNotOneCharacter fails: 'My Note.m' != 'My Note', 'note.m' != 'note', '.m' != '.md'; fix restored from stash, test green"
result: failed
evidence_kind: product-test
revision: bc5e6e09f24279aece9a9e12cc9d2f92abbf844e
content: 076138de37449280fccec5ced3dc2646fa3b3818a5fe6e81769c71456e9eac82
environment: local-macos-arm64
criteria: [TOB-9]
requirements: [REQ-vault-12]
contracts: []
limitations: []
observed: 2026-11-25T21:03:30Z
actor:
  - agent: pi-t194
    model: Qwen3.8-27B-oQ6e-mtp
    terminal: t194
---
**with the fix stashed (old one-character trim), testIndexTitleFallbackDropsTheMdExtensionNotOneCharacter fails: 'My Note.m' != 'My Note', 'note.m' != 'note', '.m' != '.md'; fix restored from stash, test green.**

Recorded as failed in local-macos-arm64 at revision bc5e6e09f242, observed 2026-11-25T21:03:30Z.

## Key failing lines

- XCTAssertEqual failed: ("My Note.m") is not equal to ("My Note")
