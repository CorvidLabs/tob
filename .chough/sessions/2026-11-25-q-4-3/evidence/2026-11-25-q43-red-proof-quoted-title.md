---
kind: evidence
id: 2026-11-25-q43-red-proof-quoted-title
aliases: []
claim: "with the fix stashed (old raw-value return), testFrontMatterTitleDropsSurroundingYamlQuotes fails: \"X\" != X, 'X' != X, \"Quoted Note\" != Quoted Note; fix restored from stash, test green"
result: failed
evidence_kind: product-test
revision: 3b325caf67e59bd1a11330dc1620ac60fecd9162
content: 9d8775abd271d48a62a7626981c11fb283943fc3dabadc33bd1d45d19a287364
environment: local-macos-arm64
criteria: [TOB-9]
requirements: [REQ-vault-12]
contracts: []
limitations: []
observed: 2026-11-25T21:09:50Z
actor:
  - agent: pi-t194
    model: Qwen3.8-27B-oQ6e-mtp
    terminal: t194
---
**with the fix stashed (old raw-value return), testFrontMatterTitleDropsSurroundingYamlQuotes fails: "X" != X, 'X' != X, "Quoted Note" != Quoted Note; fix restored from stash, test green.**

Recorded as failed in local-macos-arm64 at revision 3b325caf67e5, observed 2026-11-25T21:09:50Z.

## Key failing lines

- XCTAssertEqual failed: ("Optional(\"\\\"X\\\"\")") is not equal to ("Optional(\"X\")")
