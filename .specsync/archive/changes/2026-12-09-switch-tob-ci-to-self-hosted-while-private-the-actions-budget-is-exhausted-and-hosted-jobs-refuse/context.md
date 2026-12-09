---
change: switch-tob-ci-to-self-hosted-while-private-the-actions-budget-is-exhausted-and-hosted-jobs-refuse
artifact: context
---

# Context

Leif's decision (2026-12-09, pi chat, verbatim: "OHHH OMG PLEASE SWITCH ALL
TO SELF-HOSTED ... we fucked up and switched to github hosted, but didn't
make the repo public and then that burned all of our actions so this is our
fault and the repo tob caused it"): the GitHub Actions budget is exhausted —
observed live on PR #107 run 48339889475, where the hosted guard job refused
to start ("The job was not started because an Actions budget is preventing
further use") and the build job was skipped. All workflows move back to the
self-hosted runner while the repository is private; release.yml (forced to
hosted macos-15 by the Grok-audit change earlier today) returns to
`[self-hosted, macOS, ARM64]`; the guard job leaves ubuntu-latest and its
hosted-release check is inverted to the two-phase policy (private: hosted
release = fail; public: any self-hosted runs-on = fail, now matched on
runs-on lines only so comments cannot false-fail). REQ-ci-1 re-amended.
Public visibility remains gated on the Grok round-3 re-test of released 0.6.0
plus Leif's explicit go; the visibility switch moves everything back to
hosted-only (REQ-ci-1 two-phase, unchanged).
