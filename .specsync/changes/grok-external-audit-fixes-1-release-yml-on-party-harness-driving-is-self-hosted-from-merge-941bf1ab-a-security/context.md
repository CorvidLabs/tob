---
change: grok-external-audit-fixes-1-release-yml-on-party-harness-driving-is-self-hosted-from-merge-941bf1ab-a-security
artifact: context
---

# Context

Leif took an external audit from Grok (2026-12-07) on the day's work. Every
claim was verified against the tree before acting; the confirmed findings:
(1) merge 941bf1ab left release.yml self-hosted on party-harness-driving —
a security regression the commit message claimed was fixed; (2) verification
artifacts carry file manifests, not test output; (3) the daemon persistence
test is single-process and the socket serves on getpeereid failure; (4)
approval records reuse one quote across contradictory changes and cite scope
words as ship words; (5) two agents sharing one checkout wiped a worker's
files twice. Leif approved the full five-part fix plan ("I approve go").

## Lesson (2026-12-09, this session)

Two approved changes modifying the same requirement block each other at
`specsync change check`: a dependency ordering demands the first change be
accepted (shipped) before the second can check, and a text-rebase of one
delta into a union does not clear the semantic conflict while both changes
stay active. Lesson for this module: land same-requirement changes
back-to-back in one sequence — approve, implement, check, ship the first
before approving the second — or fold both into one change at intent time.
