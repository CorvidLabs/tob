---
change: release-0-4-1-version-bump-pins-agree
---
# Context

The 0.4.1 batch merged as #70 (every SpecSync change archived,
corvid-agent-reviewed, Leif's gates recorded) but the release commit b128328
bumped only TobKit.version, the CLI pin and the CHANGELOG. corvid-agent's
review of PR #71 found the other pins still saying 0.4.0: the spec
requirements/testing checklists (specs/core, specs/package), README, and the
test's failure messages. This change makes every pin agree on 0.4.1.
