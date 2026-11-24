# Lesson bundle: readme-user-guide

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: README becomes the user guide: install, setup and daily use with the tob binary; developer and agent material moves to docs/DEVELOPERS.md and docs/AGENTS.md
- **Kind**: Feature
- **Paths**: README.md, docs/DEVELOPERS.md, docs/AGENTS.md, scripts/install.sh, .github/workflows/ci.yml, .github/workflows/release.yml, .specsync/changes/readme-user-guide
- **Acceptance**: README is user-first with zero swift run invocations; developers/agents material lives in docs/DEVELOPERS.md and docs/AGENTS.md; all README links resolve; curl installer + release workflow added; CI fully on the Mac runner; no code changes; swift build green

## Evidence

- Verification commit: `c411db6e54f8e8ade51012cef9e1cf8aea1dad93`
- Base commit: `4a75b4fd31657d48620c256983c521aa549ff463`
- Verified by: `specsync check (no spec in scope)`

## From the change's context.md

# Context — readme-user-guide

Leif asked (2026-11-24, pi chat t14z): "update the readme so Tob is easier to
setup / install and then use.. and we can stop using swift run ... and just
use tob.. as the README should be for users.. we can have docs for developers
and agents". The old README mixed user commands (`swift run tob …` everywhere),
dependency dogfood tables, model-team detail and developer layout in one 390-line
file. English only (Leif's explicit rule this session).

## From the change's testing.md

# Testing — readme-user-guide

Docs-only change: no tests to add. Checks run: `grep -c 'swift run' README.md`
= 0; every README doc link resolves on disk; `swift build` green after the
change. Verification environment: local-macos-arm64.

## Where these lessons go

This change declared no affected specs, so there is no module context to fold into.
