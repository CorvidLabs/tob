---
id: readme-user-guide
state: implementing
type: feature
base_commit: 4a75b4fd31657d48620c256983c521aa549ff463
---

# README becomes the user guide: install, setup and daily use with the tob binary; developer and agent material moves to docs/DEVELOPERS.md and docs/AGENTS.md

## Intent

README becomes the user guide: install, setup and daily use with the tob binary; developer and agent material moves to docs/DEVELOPERS.md and docs/AGENTS.md

## Affected Canonical Specs

- None

## Acceptance Criteria

- README is user-first with zero swift run invocations; developers/agents material lives in docs/DEVELOPERS.md and docs/AGENTS.md; all README links resolve; curl installer + release workflow added; CI fully on the Mac runner; no code changes; swift build green

## No-spec Rationale

Docs-only restructure: README.md, docs/DEVELOPERS.md and docs/AGENTS.md are not owned by any canonical spec (specs/ cover core, dashboard, image, omlx, package, pi, vault code modules); no requirement text changes
