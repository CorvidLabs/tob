---
change: grok-external-audit-fixes-1-release-yml-on-party-harness-driving-is-self-hosted-from-merge-941bf1ab-a-security
artifact: research
---

# Research

- Grok audit claims all verified: release.yml self-hosted on branch (rg),
  verification.json = manifest only (no swift test output), persistence test
  single-process (read), serve() continues on getpeereid failure (read),
  chmod result ignored (read), same quote in two reviews.json files (read),
  scope-approval words cited as ship review (read), Shell.run SIGTERM-only
  (read), offCooperativePool since Dec 3 (git log).
- ci.spec.md's invariant only covers pull_request jobs — release.yml's
  hosted-only rule lives in the requirement and the guard makes it enforced.
