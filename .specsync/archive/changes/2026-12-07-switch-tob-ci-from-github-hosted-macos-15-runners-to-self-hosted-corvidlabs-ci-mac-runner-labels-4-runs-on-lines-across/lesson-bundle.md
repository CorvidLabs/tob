# Lesson bundle: switch-tob-ci-from-github-hosted-macos-15-runners-to-self-hosted-corvidlabs-ci-mac-runner-labels-4-runs-on-lines-across

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Switch tob CI from GitHub-hosted macos-15 runners to self-hosted CorvidLabs CI Mac runner labels: 4 runs-on lines across ci.yml, release.yml, chough-labels.yml change to [self-hosted, macOS, corvidlabs-ci]; nothing else changes
- **Kind**: Operations
- **Paths**: .github/workflows/ci.yml, .github/workflows/release.yml, .github/workflows/chough-labels.yml
- **Acceptance**: grep -rn runs-on .github/workflows/ shows every occurrence as self-hosted with the corvidlabs-ci label and zero macos-15; no other lines in the three workflow files changed (git diff limited to runs-on lines); the next push runs CI on the self-hosted runner

## Evidence

- Verification commit: `fc1f886c9a05201e86c1c37a36029d0a046261d6`
- Base commit: `01aa552bf871db70bfda735cc7101bf95ad33301`
- Verified by: `specsync check --spec ci`

## From the change's context.md

# Context

CorvidLabs ran out of GitHub-hosted Actions minutes (Leif, 2026-12-06, pi
chat: switch to self-hosted, then "yes now.. make qwen do it NOW"). The qwen
worker first refused to edit under the ticket-B session - correct per the
workflow - so this dedicated ops change exists for that edit.

## From the change's design.md

# Design

No design surface: a four-line label edit across three workflow files, verified
by grep, proven end to end by the next CI run on the self-hosted runner.

## From the change's testing.md

# Testing

- grep -rn runs-on .github/workflows/ shows zero macos-15 and four
  self-hosted occurrences with the corvidlabs-ci label.
- git diff limited to the four runs-on lines.
- End-to-end: the next push schedules on the self-hosted runner.

## Where these lessons go

This change declared no affected specs, so there is no module context to fold into.
