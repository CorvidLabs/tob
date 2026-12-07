---
change: grok-external-audit-fixes-1-release-yml-on-party-harness-driving-is-self-hosted-from-merge-941bf1ab-a-security
artifact: testing
---

# Testing

- rg: release.yml macos-15; guard job present in ci.yml on a hosted runner.
- Unit tests: getpeereid-failure closes; chmod failure refuses the bind;
  one-writer refusal names the holder.
- Second-process persistence test: spawn in one process, status in another.
- Full swift test suite green; lint clean.
- Requirement evidence: raw swift test summary line + commit SHA + exit code
  recorded here (the standard the audit demands).
