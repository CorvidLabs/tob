---
kind: evidence
id: 2026-11-26-vault-boundary-red-proof-index-leak
aliases: []
claim: "with the indexEntries fix stashed (landed main behaviour), testIndexSkipsSymlinkedAndNonRegularNotes fails: entries are ['regular.md', 'x.md'] and the rebuilt index carries the outside note's title (XCTAssertEqual failed: (\"[\\\"regular.md\\\", \\\"x.md\\\"]\") is not equal to (\"[\\\"regular.md\\\"]\"); XCTAssertFalse failed on 'Leif Human Note' in the index content); with the fix in place the test passes"
result: failed
evidence_kind: product-test
revision: 097ec0c7ff6cbb6012a5c3aaf395175dd0e54872
content: af88582e9e55e8b8e778ed6b910cde363a37170149f9e13174d515e09c6aeaad
environment: local-macos-arm64
criteria: [TOB-9]
requirements: [REQ-vault-12]
contracts: []
limitations: []
observed: 2026-11-26T03:24:40Z
actor:
  - agent: pi-t194
    model: Qwen3.8-27B-oQ6e-mtp
    terminal: t194
---
**with the indexEntries fix stashed (landed main behaviour), testIndexSkipsSymlinkedAndNonRegularNotes fails: entries are ['regular.md', 'x.md'] and the rebuilt index carries the outside note's title (XCTAssertEqual failed: ("[\"regular.md\", \"x.md\"]") is not equal to ("[\"regular.md\"]"); XCTAssertFalse failed on 'Leif Human Note' in the index content); with the fix in place the test passes.**

Recorded as failed in local-macos-arm64 at revision 097ec0c7ff6c, observed 2026-11-26T03:24:40Z.

## Key failing lines

- XCTAssertEqual failed: ("[\"regular.md\", \"x.md\"]") is not equal to ("[\"regular.md\"]") - the escaping symlink must not be indexed
