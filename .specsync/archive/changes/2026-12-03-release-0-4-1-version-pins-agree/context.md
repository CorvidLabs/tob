---
change: release-0-4-1-version-pins-agree
---
# Context

The 0.4.1 batch merged as #70 (corvid-agent-reviewed, all gates recorded) and
the release commit b128328 bumped TobKit.version + the CHANGELOG. corvid-agent's
review of PR #71 found the remaining pins still saying 0.4.0; its #72 review of
the first pins PR found the deltas had replaced whole requirement paragraphs.
This change changes ONLY the version strings: the original requirement text
(subcommand list, shared-constant rule, ACs) is preserved verbatim. The two
stale TobKit v0.2.0 pins (astra's 0.4.1 fast-follow) come along.
