---
kind: evidence
id: 2026-12-05-tc-core-agent-panel-appendix
aliases: []
claim: "Ran swift test --filter CharacterTests for TC-core-agent-panel-appendix: passed (exit 0)."
result: passed
evidence_kind: product-test
method: automated
track: functional
case: [TC-core-agent-panel-appendix]
case_digest: [f7be9626f9ff1bc930aaaee1d0ac8c4cac42fa3b7acb394938834ba8746b5267]
command: [swift, test, --filter, CharacterTests]
exit_code: 0
duration_seconds: 2
revision: a53a92f6e8581ee9027df9e8ec72dae6856a1d22
content: 43386c36a40106ada44337756c3472f42d170136b6358e8a0b11ea8de19e4a88
environment: local
fingerprint: sha256:8c33bfdb54caf39c2f9cdd0c74aca05a72e8d6c16c0568f23cc55183381267f4
criteria: [TOB-9]
requirements: [REQ-core-26]
contracts: [specs/core/core.spec.md]
limitations:
  - outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected
  - inherited environment variables were not recorded
observed: 2026-12-05T15:22:52Z
actor:
  - terminal: t14z
---
**Ran swift test --filter CharacterTests for TC-core-agent-panel-appendix: passed (exit 0).**

Recorded as passed in local at revision a53a92f6e858, observed 2026-12-05T15:22:52Z. The raw log stays in the machine-local store.
