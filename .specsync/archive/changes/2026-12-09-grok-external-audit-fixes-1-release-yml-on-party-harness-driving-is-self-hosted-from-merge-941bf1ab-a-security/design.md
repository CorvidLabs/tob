---
change: grok-external-audit-fixes-1-release-yml-on-party-harness-driving-is-self-hosted-from-merge-941bf1ab-a-security
artifact: design
---

# Design

- Guard job: hosted runner, shell step greps release.yml for `macos-15`
  (fail otherwise) and, when `github.event.repository.private == false`,
  greps all workflows for `self-hosted` (fail if found).
- One-writer: `tob harness run` writes `.git/tob-writer-<pid>` with boot-id +
  timestamp and scans for live holders (pid alive + same boot) before
  spawning; refusal names the holder's pid/cwd. Stale entries are removed.
- Daemon socket: serve() returns on getpeereid != 0-success (any failure
  closes); chmod failure aborts the bind with a plain error.
- Persistence test: XCTest spawns `swift run tob daemon rune status` (or a
  tiny helper executable) as a second process against the test daemon.
