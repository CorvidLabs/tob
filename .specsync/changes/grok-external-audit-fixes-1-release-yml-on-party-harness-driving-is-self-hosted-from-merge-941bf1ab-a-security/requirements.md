---
change: grok-external-audit-fixes-1-release-yml-on-party-harness-driving-is-self-hosted-from-merge-941bf1ab-a-security
artifact: requirements
---

# Requirements

Deltas: core (REQ-core-54 hardened + REQ-core-56 one-writer) and ci (REQ-ci-1
guard enforcement). Applied to specs when the change clears.

## G4 — approval-binding and verification-evidence standards (requirement text)

Recorded here per the change's acceptance criterion 4; the tool layer that
enforces them is a separate follow-up ticket, not this change.

### REQ-records-standards-1 — approval binding

A recorded human approval SHALL bind to exactly one change by digest: the
record carries the change id, the approved delta digests at approval time,
the approver's words verbatim, where the words were spoken (session id,
message, time), and who recorded them. A quotation that cannot be resolved
to the approver's own message in that place SHALL be treated as a fabricated
approval: the record is void and is a gate violation.

- Scope words ("yes", "go ahead", "approved") close only the gates the
  question named; a scope approval does not close a review gate, and a review
  verdict does not close a scope gate.
- An agent SHALL NOT record, relay, or fill in any part of an approval the
  human did not state; recording an agent's own words as the approver's is a
  fabrication.
- Re-approval after a send-back binds to the new definition's digests; the
  prior approval's record stays in history, marked superseded.

### REQ-records-standards-2 — verification evidence

A verification claim SHALL store, with the change that makes it: the raw
summary line of the test runner (e.g. `Executed N tests, with M failures`),
the exit code, the working-tree SHA the run ran at, and the command line that
produced it. A claim that cannot produce these fields is `not-run`, never
`passed`. A suite-level claim (`swift test` green) SHALL come from a full
run, not a filtered subset, and the recorded SHA must be an ancestor-reachable
state of the tree the evidence describes.

- A review verdict recorded against artifacts other than the code under
  review (e.g. an evidence line recorded against a docs commit instead of the
  reviewed HEAD) SHALL be rejected as misbound evidence.
- Filtered or targeted test runs MAY be recorded as supporting observations,
  but never as the suite-level gate evidence.
